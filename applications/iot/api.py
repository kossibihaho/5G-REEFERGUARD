"""API de consultation des mesures et des alertes (partie 4)."""

import os

import psycopg2
from fastapi import FastAPI, HTTPException, Query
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
        ORDER BY measured_at DESC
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
            ORDER BY created_at DESC
            LIMIT %s
        """, (container_id, limit))
    return query("""
        SELECT container_id, alert_type, detail, created_at
        FROM alerts
        ORDER BY created_at DESC
        LIMIT %s
    """, (limit,))
