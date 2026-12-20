"""Agent IoT simulé : envoie des mesures de conteneur frigorifique via MQTT.

Usage (exemple) :
    python3 agent.py --agent-id agent-001 --container-id CONT-001 \
        --host localhost --user agents --password "MOT_DE_PASSE"

Un agent envoie un message toutes les --interval secondes.
Avec --scenario alerte, les mesures dépassent périodiquement les seuils.
"""

import argparse
import json
import random
import time
from datetime import datetime, timezone

import paho.mqtt.client as mqtt

# Seuils (à valider avec l'équipe, voir applications/iot/README.md)
TEMP_MAX = -15.0
HUM_MAX = 90.0


def build_message(agent_id, container_id, sequence, scenario):
    """Crée une mesure au format commun défini dans le README."""
    if scenario == "alerte" and sequence % 10 == 0:
        temperature = round(random.uniform(TEMP_MAX + 1, TEMP_MAX + 5), 1)
        humidity = round(random.uniform(HUM_MAX + 1, 99.0), 1)
    else:
        temperature = round(random.uniform(-19.0, -17.0), 1)
        humidity = round(random.uniform(70.0, 85.0), 1)

    return {
        "message_id": f"{agent_id}-{sequence:06d}",
        "container_id": container_id,
        "agent_id": agent_id,
        "sequence": sequence,
        "timestamp": datetime.now(timezone.utc).isoformat(timespec="milliseconds").replace("+00:00", "Z"),
        "temperature": temperature,
        "humidity": humidity,
        "reefer_status": "on",
        "door_open": random.random() < 0.05,
    }


def main():
    parser = argparse.ArgumentParser(description="Agent IoT simulé (MQTT)")
    parser.add_argument("--agent-id", required=True)
    parser.add_argument("--container-id", required=True)
    parser.add_argument("--host", default="localhost")
    parser.add_argument("--port", type=int, default=1883)
    parser.add_argument("--user", required=True)
    parser.add_argument("--password", required=True)
    parser.add_argument("--interval", type=float, default=5.0, help="secondes entre deux mesures")
    parser.add_argument("--count", type=int, default=0, help="nombre de messages (0 = infini)")
    parser.add_argument("--scenario", choices=["normal", "alerte"], default="normal")
    args = parser.parse_args()

    topic = f"reeferguard/containers/{args.container_id}/telemetry"
	
    client = mqtt.Client(client_id=args.agent_id)
    client.username_pw_set(args.user, args.password)
    client.connect(args.host, args.port)
    client.loop_start()

    sequence = 1
    try:
        while args.count == 0 or sequence <= args.count:
            message = build_message(args.agent_id, args.container_id, sequence, args.scenario)
            # QoS 1 : au moins une fois (choix documenté dans le README)
            client.publish(topic, json.dumps(message), qos=1)
            print(f"[{args.agent_id}] envoi seq={sequence} T={message['temperature']} H={message['humidity']}")
            sequence += 1
            time.sleep(args.interval)
    except KeyboardInterrupt:
        pass
    finally:
        client.loop_stop()
        client.disconnect()


if __name__ == "__main__":
    main()
