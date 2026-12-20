"""Backend : reçoit les mesures MQTT, les enregistre par lots, génère les alertes
et détecte les terminaux silencieux."""

import argparse
import json
import queue
import threading
import time
from datetime import datetime, timezone

import paho.mqtt.client as mqtt
import psycopg2
from psycopg2.extras import execute_values

# Seuils (à valider avec l'équipe, voir applications/iot/README.md)
TEMP_MAX = -15.0
HUM_MAX = 90.0

# Taille maximale d'un lot et délai avant écriture forcée (secondes)
BATCH_SIZE = 200
BATCH_DELAY = 0.5

INSERT_MEASUREMENTS_SQL = """
    INSERT INTO measurements
        (message_id, container_id, agent_id, sequence, measured_at,
         temperature, humidity, reefer_status, door_open, received_at)
    VALUES %s
    ON CONFLICT (message_id) DO NOTHING
    RETURNING message_id
"""

INSERT_ALERT_SQL = """
    INSERT INTO alerts (message_id, container_id, alert_type, detail)
    VALUES %s
"""

# Conteneurs silencieux depuis trop longtemps, sans alerte depuis leur dernier envoi
SILENCE_SQL = """
    SELECT m.container_id, m.last_seen
    FROM (
        SELECT container_id, MAX(received_at) AS last_seen
        FROM measurements
        GROUP BY container_id
    ) m
    WHERE m.last_seen < now() - (%s * interval '1 second')
      AND NOT EXISTS (
        SELECT 1 FROM alerts a
        WHERE a.container_id = m.container_id
          AND a.alert_type = 'terminal_silencieux'
          AND a.created_at > m.last_seen
      )
"""


def parse_message(payload):
    """Valide un message et renvoie un dictionnaire prêt pour la base.
    Lève ValueError si le message est invalide."""
    data = json.loads(payload)
    measured_at = datetime.fromisoformat(data["timestamp"].replace("Z", "+00:00"))
    msg = {
        "message_id": str(data["message_id"]),
        "container_id": str(data["container_id"]),
        "agent_id": str(data["agent_id"]),
        "sequence": int(data["sequence"]),
        "measured_at": measured_at,
        "temperature": float(data["temperature"]),
        "humidity": float(data["humidity"]),
        "reefer_status": str(data["reefer_status"]),
        "door_open": bool(data["door_open"]),
        # Heure de réception par le backend (avant la mise en lot), pour mesurer le délai réel
        "received_at": datetime.now(timezone.utc),
    }
    # Limites de schema.sql : un seul champ hors limites ferait échouer tout le lot à l’écriture
    for champ, taille in (("message_id", 64), ("container_id", 32), ("agent_id", 32), ("reefer_status", 8)):
        if not msg[champ] or len(msg[champ]) > taille:
            raise ValueError(f"{champ} vide ou de plus de {taille} caractères")
    if not 1 <= msg["sequence"] <= 2147483647:
        raise ValueError("sequence hors des limites d’un INTEGER")
    if not (-100.0 <= msg["temperature"] <= 100.0 and 0.0 <= msg["humidity"] <= 100.0):
        raise ValueError("température ou humidité hors des plages physiques (ou NaN)")
    if not isinstance(data["door_open"], bool):
        raise ValueError("door_open doit être un booléen")
    return msg


def check_thresholds(data):
    """Retourne la liste des alertes (type, détail) pour une mesure."""
    alerts = []
    if data["temperature"] > TEMP_MAX:
        alerts.append((
            "temperature_haute",
            f"température {data['temperature']} °C au-dessus du seuil {TEMP_MAX} °C",
        ))
    if data["humidity"] > HUM_MAX:
        alerts.append((
            "humidite_haute",
            f"humidité {data['humidity']} % au-dessus du seuil {HUM_MAX} %",
        ))
    return alerts


def flush(conn, batch):
    """Écrit un lot de mesures et leurs alertes, en une seule transaction.
    Renvoie False si la connexion à la base est perdue : le lot doit alors être réécrit."""
    try:
        rows = [(
            d["message_id"], d["container_id"], d["agent_id"], d["sequence"],
            d["measured_at"], d["temperature"], d["humidity"],
            d["reefer_status"], d["door_open"], d["received_at"],
        ) for d in batch]
        with conn.cursor() as cur:
            # Un seul INSERT pour tout le lot ; RETURNING donne les lignes vraiment nouvelles
            inserted = execute_values(cur, INSERT_MEASUREMENTS_SQL, rows, fetch=True)
            new_ids = {row[0] for row in inserted}
            alert_rows = []
            for d in batch:
                # Alertes seulement pour une mesure nouvelle (pas un doublon)
                if d["message_id"] in new_ids:
                    for alert_type, detail in check_thresholds(d):
                        alert_rows.append((d["message_id"], d["container_id"], alert_type, detail))
                        print(f"ALERTE {alert_type} : {d['container_id']} – {detail}")
            if alert_rows:
                execute_values(cur, INSERT_ALERT_SQL, alert_rows)
        conn.commit()
        print(f"lot enregistré : {len(batch)} message(s)")
    except Exception as err:
        if conn.closed:
            # Base redémarrée ou injoignable : on garde le lot, writer_loop reconnecte puis réessaie
            print(f"ERREUR connexion à la base perdue : {err}")
            return False
        conn.rollback()
        print(f"ERREUR écriture du lot ({len(batch)} message(s)) : {err}")
        if len(batch) > 1:
            # Filet de sécurité : réécriture message par message, seul le message fautif est perdu
            return all(flush(conn, [d]) for d in batch)
    return True


def writer_loop(q, stop_event, conn, args):
    """Thread qui vide la file et écrit les mesures par lots."""
    batch = []
    last_write = time.time()
    while not stop_event.is_set() or not q.empty() or batch:
        try:
            batch.append(q.get(timeout=0.1))
        except queue.Empty:
            pass
        if batch and (len(batch) >= BATCH_SIZE or time.time() - last_write >= BATCH_DELAY):
            while not flush(conn, batch):
                conn = connect_db(args)  # reconnexion, puis nouvel essai du même lot
            batch = []
            last_write = time.time()


def make_on_message(q):
    def on_message(client, userdata, msg):
        try:
            q.put(parse_message(msg.payload))
        except (ValueError, KeyError, TypeError, AttributeError) as err:
            print(f"message ignoré ({err}) : {msg.payload[:120]!r}")
    return on_message


def make_on_connect(topic):
    def on_connect(client, userdata, flags, rc, *args):
        # Réabonnement à chaque connexion (après un redémarrage du broker)
        client.subscribe(topic, qos=1)
        print("connecté au broker, abonnement à", topic)
    return on_connect


def check_silence(conn, silence_seconds):
    """Crée une alerte pour chaque conteneur silencieux depuis trop longtemps."""
    try:
        with conn.cursor() as cur:
            cur.execute(SILENCE_SQL, (silence_seconds,))
            for container_id, last_seen in cur.fetchall():
                detail = (f"aucun message depuis {last_seen:%H:%M:%S} "
                          f"(délai {silence_seconds:.0f} s dépassé)")
                cur.execute("INSERT INTO alerts (message_id, container_id, alert_type, detail) VALUES (%s, %s, %s, %s)", (
                    f"silence-{container_id}-{int(time.time())}", container_id,
                    "terminal_silencieux", detail,
                ))
                print(f"ALERTE terminal_silencieux : {container_id} – {detail}")
        conn.commit()
    except Exception as err:
        if not conn.closed:  # connexion perdue : rien à annuler, main() reconnecte
            conn.rollback()
        print(f"ERREUR vérification du silence : {err}")


def connect_db(args):
    """Ouvre une connexion à PostgreSQL et réessaie toutes les 2 s tant que la base ne répond pas."""
    while True:
        try:
            return psycopg2.connect(
                host=args.db_host, dbname=args.db_name,
                user=args.db_user, password=args.db_password,
            )
        except psycopg2.OperationalError as err:
            print(f"base injoignable ({err}), nouvel essai dans 2 s")
            time.sleep(2)


def main():
    parser = argparse.ArgumentParser(description="Backend MQTT -> PostgreSQL")
    parser.add_argument("--mqtt-host", default="localhost")
    parser.add_argument("--mqtt-user", default="agents")
    parser.add_argument("--mqtt-password", required=True)
    parser.add_argument("--db-host", default="localhost")
    parser.add_argument("--db-name", default="reeferguard")
    parser.add_argument("--db-user", default="reeferguard")
    parser.add_argument("--db-password", required=True)
    parser.add_argument("--silence-seconds", type=float, default=60.0,
                        help="délai avant alerte « terminal silencieux »")
    parser.add_argument("--check-every", type=float, default=10.0,
                        help="fréquence de vérification du silence (secondes)")
    args = parser.parse_args()

    topic = "reeferguard/containers/+/telemetry"
    q = queue.Queue()
    stop_event = threading.Event()

    # Connexion dédiée à l'écriture, une dédiée au silence (chacune utilisée par un seul thread)
    conn_writer = connect_db(args)
    conn_check = connect_db(args)

    writer = threading.Thread(target=writer_loop, args=(q, stop_event, conn_writer, args), daemon=True)
    writer.start()

    # Session persistante : Mosquitto garde les messages pendant une déconnexion du backend
    client = mqtt.Client(client_id="backend-reeferguard", clean_session=False)
    client.username_pw_set(args.mqtt_user, args.mqtt_password)
    client.on_message = make_on_message(q)
    client.on_connect = make_on_connect(topic)
    client.reconnect_delay_set(min_delay=1, max_delay=10)
    client.connect(args.mqtt_host, 1883)
    client.loop_start()

    print(f"Backend démarré (silence après {args.silence_seconds:.0f} s). Ctrl+C pour arrêter.")
    try:
        while True:
            time.sleep(args.check_every)
            if conn_check.closed:
                conn_check = connect_db(args)
            check_silence(conn_check, args.silence_seconds)
    except KeyboardInterrupt:
        pass
    finally:
        client.loop_stop()
        client.disconnect()
        stop_event.set()
        writer.join(timeout=5)
        conn_writer.close()
        conn_check.close()


if __name__ == "__main__":
    main()
