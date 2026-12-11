#!/bin/bash
# Usage : ./run_agents.sh NB_AGENTS [INTERVALLE] [NB_MESSAGES]
N=${1:-10}
INTERVAL=${2:-2}
COUNT=${3:-30}
PASS='ert'

for i in $(seq -w 1 "$N"); do
  python3 agent.py --agent-id "agent-$i" --container-id "CONT-$i" \
    --user agents --password "$PASS" \
    --interval "$INTERVAL" --count "$COUNT" > "logs_agent_$i.txt" 2>&1 &
done

wait
echo "Terminé : $N agents, $COUNT messages chacun."
