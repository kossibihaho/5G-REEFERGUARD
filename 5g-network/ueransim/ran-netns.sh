#!/usr/bin/env bash
# Réseau d'accès simulé : un espace de noms par UE, relié au gNodeB par un pont.
# Usage : sudo ./ran-netns.sh up | down | status
set -euo pipefail

BR=br-ran
HOST_IP=10.200.0.1/24
declare -A NS_IP=( [ue-embb]=10.200.0.11 [ue-miot]=10.200.0.12 )

up() {
  if ! ip link show "$BR" >/dev/null 2>&1; then
    ip link add "$BR" type bridge
    ip addr add "$HOST_IP" dev "$BR"
    ip link set "$BR" up
  fi
  for ns in "${!NS_IP[@]}"; do
    if ip netns exec "$ns" true 2>/dev/null; then continue; fi
    ip netns del "$ns" 2>/dev/null || true
    ip link del "v-$ns" 2>/dev/null || true
    ip netns add "$ns"
    ip link add "v-$ns" type veth peer name "v-$ns-p"
    ip link set "v-$ns" master "$BR"
    ip link set "v-$ns" up
    ip link set "v-$ns-p" netns "$ns"
    ip netns exec "$ns" ip addr add "${NS_IP[$ns]}/24" dev "v-$ns-p"
    ip netns exec "$ns" ip link set "v-$ns-p" up
    ip netns exec "$ns" ip link set lo up
  done
}

down() {
  for ns in "${!NS_IP[@]}"; do
    ip netns del "$ns" 2>/dev/null || true
    ip link del "v-$ns" 2>/dev/null || true
  done
  ip link del "$BR" 2>/dev/null || true
}

status() {
  ip -br addr show "$BR" 2>/dev/null || echo "$BR absent"
  for ns in "${!NS_IP[@]}"; do
    echo "--- $ns"
    ip netns exec "$ns" ip -br addr 2>/dev/null || echo "espace de noms absent"
  done
}

case "${1:-}" in
  up) up ;;
  down) down ;;
  status) status ;;
  *) echo "Usage : $0 up|down|status" >&2; exit 1 ;;
esac
