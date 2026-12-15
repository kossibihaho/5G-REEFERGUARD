#!/bin/bash
# Usage : [MQTT_HOST=adresse] ./run_agents.sh NB_AGENTS [INTERVALLE] [NB_MESSAGES]
N=${1:-10}
INTERVAL=${2:-2}
COUNT=${3:-30}
PASS='ert'
HOST="${MQTT_HOST:-localhost}"   # adresse du courtier vue depuis les agents

for i in $(seq -w 1 "$N"); do
  python3 agent.py --agent-id "agent-$i" --container-id "CONT-$i" \
    --host "$HOST" --user agents --password "$PASS" \
    --interval "$INTERVAL" --count "$COUNT" > "logs_agent_$i.txt" 2>&1 &
done

wait
echo "Terminé : $N agents, $COUNT messages chacun."
