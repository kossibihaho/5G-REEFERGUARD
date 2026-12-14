-- Schéma de la base reeferguard (partie 4 MIoT), PostgreSQL 16
-- Reflète exactement la base installée sur la VM de test.
-- Création (base vide) : sudo -u postgres psql -d reeferguard -f schema.sql
-- Vérification : psql -h localhost -U reeferguard -d reeferguard -c "\d measurements"

CREATE TABLE IF NOT EXISTS measurements (
    id            SERIAL PRIMARY KEY,
    message_id    VARCHAR(64)  NOT NULL UNIQUE,   -- identifiant unique : évite les doublons
    container_id  VARCHAR(32)  NOT NULL,          -- conteneur mesuré, ex. CONT-001
    agent_id      VARCHAR(32)  NOT NULL,          -- agent simulé, ex. agent-001
    sequence      INTEGER      NOT NULL,          -- numéro croissant par agent
    measured_at   TIMESTAMPTZ  NOT NULL,          -- date de la mesure (UTC, envoyée par l'agent)
    temperature   REAL         NOT NULL,          -- °C
    humidity      REAL         NOT NULL,          -- %
    reefer_status VARCHAR(8)   NOT NULL,          -- 'on' ou 'off'
    door_open     BOOLEAN      NOT NULL,
    received_at   TIMESTAMPTZ  NOT NULL DEFAULT now()  -- date de réception par le backend
);

CREATE TABLE IF NOT EXISTS alerts (
    id           SERIAL PRIMARY KEY,
    message_id   VARCHAR(64)  NOT NULL,           -- mesure déclencheuse (ou identifiant de silence)
    container_id VARCHAR(32)  NOT NULL,
    alert_type   VARCHAR(32)  NOT NULL,           -- temperature_haute, humidite_haute, terminal_silencieux
    detail       TEXT         NOT NULL,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now()
);
