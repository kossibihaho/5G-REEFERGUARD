"""API de consultation des mesures et des alertes, avec endpoint /metrics pour Prometheus."""

import os

import psycopg2
from fastapi import FastAPI, HTTPException, Query
from fastapi.responses import Response
from prometheus_client import CONTENT_TYPE_LATEST, CollectorRegistry, Gauge, generate_latest
from psycopg2.extras import RealDictCursor

DB_CONFIG = dict(
    host=os.getenv("DB_HOST", "localhost"),
    dbname="reeferguard",
    user="reeferguard",
    password=os.getenv("DB_PASSWORD", "db-lab-2026"),
)

app = FastAPI(title="5G-REEFERGUARD - API MIoT")


def query(sql, params=()):
    """Exécute une requête SELECT et renvoie les lignes sous forme de dictionnaires."""
    conn = psycopg2.connect(**DB_CONFIG)
    try:
        with conn.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(sql, params)
            return cur.fetchall()
    finally:
        conn.close()


@app.get("/health")
def health():
    return {"status": "ok"}


@app.get("/containers")
def list_containers():
    """Liste les conteneurs connus, avec leur nombre de mesures et leur dernier envoi."""
    return query("""
        SELECT container_id, COUNT(*) AS messages, MAX(received_at) AS last_seen
        FROM measurements
        GROUP BY container_id
        ORDER BY container_id
    """)


@app.get("/containers/{container_id}/measurements")
def container_measurements(container_id: str, limit: int = Query(20, ge=1, le=500)):
    """Dernières mesures d'un conteneur."""
    rows = query("""
        SELECT message_id, sequence, measured_at, temperature, humidity,
               reefer_status, door_open
        FROM measurements
        WHERE container_id = %s
        ORDER BY measured_at DESC, sequence DESC
        LIMIT %s
    """, (container_id, limit))
    if not rows:
        raise HTTPException(status_code=404, detail=f"aucune mesure pour {container_id}")
    return rows


@app.get("/alerts")
def list_alerts(container_id: str | None = None, limit: int = Query(50, ge=1, le=500)):
    """Dernières alertes, filtrables par conteneur."""
    if container_id:
        return query("""
            SELECT container_id, alert_type, detail, created_at
            FROM alerts
            WHERE container_id = %s
            ORDER BY created_at DESC, id DESC
            LIMIT %s
        """, (container_id, limit))
    return query("""
        SELECT container_id, alert_type, detail, created_at
        FROM alerts
        ORDER BY created_at DESC, id DESC
        LIMIT %s
    """, (limit,))


@app.get("/metrics")
def metrics():
    """Métriques applicatives au format Prometheus, calculées depuis PostgreSQL."""
    registry = CollectorRegistry()

    agents_actifs = Gauge("reeferguard_agents_actifs",
                          "Agents ayant envoyé un message dans les 60 dernières secondes",
                          registry=registry)
    messages_envoyes = Gauge("reeferguard_messages_envoyes_total",
                             "Nombre total de messages envoyés par les agents (plus grand numéro de séquence par agent)",
                             registry=registry)
    messages_total = Gauge("reeferguard_messages_recus_total",
                           "Nombre total de messages enregistrés", registry=registry)
    messages_par_seconde = Gauge("reeferguard_messages_par_seconde",
                                 "Messages reçus par seconde sur les 60 dernières secondes",
                                 registry=registry)
    taux_livraison = Gauge("reeferguard_taux_livraison",
                           "Messages reçus / plus grand numéro de séquence (de 0 à 1)",
                           registry=registry)
    alertes = Gauge("reeferguard_alertes_total", "Nombre d'alertes par type",
                    ["alert_type"], registry=registry)

    row = query("""
        SELECT
          COUNT(DISTINCT agent_id) FILTER (WHERE received_at > now() - interval '60 seconds')
            AS agents,
          COUNT(*) FILTER (WHERE received_at > now() - interval '60 seconds')
            AS recus_60s,
          COUNT(*) AS total
        FROM measurements
    """)[0]
    agents_actifs.set(row["agents"] or 0)
    messages_total.set(row["total"] or 0)
    messages_par_seconde.set((row["recus_60s"] or 0) / 60.0)

    # Par agent : messages reçus (n) et dernier numéro de séquence envoyé (max_seq)
    stats = query("""
        SELECT SUM(n)::float / NULLIF(SUM(max_seq), 0) AS taux, SUM(max_seq) AS envoyes
        FROM (
            SELECT agent_id, COUNT(*) AS n, MAX(sequence) AS max_seq
            FROM measurements
            GROUP BY agent_id
        ) t
    """)[0]
    # Taux exprimé entre 0 et 1 (convention Prometheus ; multiplier par 100 dans Grafana pour un %)
    taux_livraison.set(stats["taux"] or 0)
    messages_envoyes.set(stats["envoyes"] or 0)

    for row in query("SELECT alert_type, COUNT(*) AS n FROM alerts GROUP BY alert_type"):
        alertes.labels(alert_type=row["alert_type"]).set(row["n"])

    return Response(content=generate_latest(registry), media_type=CONTENT_TYPE_LATEST)
