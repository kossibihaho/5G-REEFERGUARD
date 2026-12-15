#!/usr/bin/env bash
# Lance le gNodeB (sur la VM) et les UE (chacun dans son espace de noms),
# en vérifiant chaque étape.
# Usage : sudo ./ran-start.sh start | stop | clean | status
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UERANSIM="${UERANSIM:-/opt/UERANSIM/build}"
CFG="${CFG:-$HERE/config}"
LOGDIR="${LOGDIR:-/var/log/reeferguard}"
UES=(ue-embb ue-miot)

wait_for() {  # fichier motif délai
  local f="$1" p="$2" t="${3:-20}" i=0
  until grep -q "$p" "$f" 2>/dev/null; do
    sleep 1; i=$((i + 1))
    if [ "$i" -ge "$t" ]; then
      echo "ECHEC : '$p' absent de $f apres ${t}s. Dernieres lignes :" >&2
      tail -n 8 "$f" >&2 || true
      return 1
    fi
  done
}

start() {
  mkdir -p "$LOGDIR"
  "$HERE/ran-netns.sh" up

  if pgrep -x nr-gnb >/dev/null; then echo "gNodeB deja lance."; else
    nohup "$UERANSIM/nr-gnb" -c "$CFG/gnb.yaml" > "$LOGDIR/gnb.log" 2>&1 &
    wait_for "$LOGDIR/gnb.log" "NG Setup procedure is successful" 20
    echo "gNodeB : connecte au coeur (NG Setup reussi)"
  fi

  for ue in "${UES[@]}"; do
    if ip netns pids "$ue" 2>/dev/null | grep -q .; then echo "$ue deja lance."; continue; fi
    ip netns exec "$ue" nohup "$UERANSIM/nr-ue" -c "$CFG/$ue.yaml" > "$LOGDIR/$ue.log" 2>&1 &
    wait_for "$LOGDIR/$ue.log" "TUN interface\[uesimtun0" 30
    ip netns exec "$ue" ip route replace default dev uesimtun0
    echo "$ue : $(ip netns exec "$ue" ip -br addr show uesimtun0 | awk '{print $1, $3}')"
  done
}

stop() {
  pkill -x nr-ue 2>/dev/null || true
  pkill -x nr-gnb 2>/dev/null || true
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    pgrep -x "nr-(ue|gnb)" >/dev/null || break
    sleep 1
  done
  pkill -9 -x "nr-(ue|gnb)" 2>/dev/null || true
  echo "gNodeB et UE arretes."
}

status() {
  pgrep -ax nr-gnb || echo "gNodeB : arrete"
  for ue in "${UES[@]}"; do
    echo "--- $ue"
    ip netns exec "$ue" ip -br addr show uesimtun0 2>/dev/null || echo "pas d'interface uesimtun0"
  done
}

case "${1:-}" in
  start) start ;;
  stop) stop ;;
  clean) stop; "$HERE/ran-netns.sh" down ;;
  status) status ;;
  *) echo "Usage : $0 start|stop|clean|status" >&2; exit 1 ;;
esac
