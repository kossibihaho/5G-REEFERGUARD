#!/bin/bash
# Usage : [MQTT_HOST=adresse] ./run_agents.sh NB_AGENTS [INTERVALLE] [NB_MESSAGES] [PREFIXE]
#   NB_AGENTS    nombre d'agents (ex. 100)
#   INTERVALLE   secondes entre deux messages (ex. 0.05)
#   NB_MESSAGES  messages par agent (ex. 200)
#   PREFIXE      optionnel ; par défaut un identifiant basé sur l'heure, pour éviter les doublons
#                entre deux tests (ex. 153012 -> agent-153012-01, CONT-153012-01)
#   MQTT_HOST    optionnel ; adresse du courtier vue depuis les agents (défaut : localhost)
N=${1:-10}
INTERVAL=${2:-2}
COUNT=${3:-30}
RUN=${4:-$(date +%H%M%S)}
PASS='ert'
HOST="${MQTT_HOST:-localhost}"   # adresse du courtier vue depuis les agents

for i in $(seq -w 1 "$N"); do
  python3 agent.py --agent-id "agent-${RUN}-$i" --container-id "CONT-${RUN}-$i" \
    --host "$HOST" --user agents --password "$PASS" \
    --interval "$INTERVAL" --count "$COUNT" > "logs_agent_$i.txt" 2>&1 &
done

wait
echo "Terminé : $N agents, $COUNT messages chacun. Identifiant de ce test : $RUN"
