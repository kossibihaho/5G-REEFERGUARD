"""Backend : reçoit les mesures MQTT, les enregistre, génère les alertes
et détecte les terminaux silencieux."""

import argparse
import json
import time

import paho.mqtt.client as mqtt
import psycopg2

TEMP_MAX = -15.0
HUM_MAX = 90.0

INSERT_MEASUREMENT_SQL = """
    INSERT INTO measurements
        (message_id, container_id, agent_id, sequence, measured_at,
         temperature, humidity, reefer_status, door_open)
    VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
    ON CONFLICT (message_id) DO NOTHING
"""

INSERT_ALERT_SQL = """
    INSERT INTO alerts (message_id, container_id, alert_type, detail)
    VALUES (%s, %s, %s, %s)
"""

# Conteneurs dont la dernière mesure est plus ancienne que le délai,
# et pour lesquels aucune alerte « silencieux » n'existe depuis cette dernière mesure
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


def make_on_message(conn):
    def on_message(client, userdata, msg):
        try:
            data = json.loads(msg.payload)
            with conn.cursor() as cur:
                cur.execute(INSERT_MEASUREMENT_SQL, (
                    data["message_id"], data["container_id"], data["agent_id"],
                    data["sequence"], data["timestamp"],
                    data["temperature"], data["humidity"],
                    data["reefer_status"], data["door_open"],
                ))
                # Les alertes ne sont créées que pour une mesure nouvelle (pas un doublon)
                if cur.rowcount == 1:
                    for alert_type, detail in check_thresholds(data):
                        cur.execute(INSERT_ALERT_SQL, (
                            data["message_id"], data["container_id"], alert_type, detail,
                        ))
                        print(f"ALERTE {alert_type} : {data['container_id']} – {detail}")
            conn.commit()
            print(f"enregistré : {data['message_id']}")
        except (ValueError, KeyError) as err:
            conn.rollback()
            print(f"message ignoré ({err}) : {msg.payload!r}")
    return on_message


def check_silence(conn, silence_seconds):
    """Crée une alerte pour chaque conteneur silencieux depuis trop longtemps."""
    with conn.cursor() as cur:
        cur.execute(SILENCE_SQL, (silence_seconds,))
        for container_id, last_seen in cur.fetchall():
            detail = (f"aucun message depuis {last_seen:%H:%M:%S} "
                      f"(délai {silence_seconds:.0f} s dépassé)")
            cur.execute(INSERT_ALERT_SQL, (
                f"silence-{container_id}-{int(time.time())}", container_id,
                "terminal_silencieux", detail,
            ))
            print(f"ALERTE terminal_silencieux : {container_id} – {detail}")
    conn.commit()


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

    # Deux connexions PostgreSQL : une pour les messages, une pour la vérification
    conn = psycopg2.connect(
        host=args.db_host, dbname=args.db_name,
        user=args.db_user, password=args.db_password,
    )
    conn_check = psycopg2.connect(
        host=args.db_host, dbname=args.db_name,
        user=args.db_user, password=args.db_password,
    )

    client = mqtt.Client(client_id="backend-reeferguard")
    client.username_pw_set(args.mqtt_user, args.mqtt_password)
    client.on_message = make_on_message(conn)
    client.connect(args.mqtt_host, 1883)
    client.subscribe("reeferguard/containers/+/telemetry", qos=1)
    client.loop_start()

    print(f"Backend démarré (silence après {args.silence_seconds:.0f} s). Ctrl+C pour arrêter.")
    try:
        while True:
            time.sleep(args.check_every)
            check_silence(conn_check, args.silence_seconds)
    except KeyboardInterrupt:
        pass
    finally:
        client.loop_stop()
        client.disconnect()
        conn.close()
        conn_check.close()


if __name__ == "__main__":
    main()
