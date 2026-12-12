#!/usr/bin/env bash
# Vérifie que le trafic vidéo passe VRAIMENT par le réseau 5G simulé.
# Envoie des pings depuis l'UE vers le récepteur et compte les paquets GTP-U (UDP 2152)
# capturés pendant ce temps. Sans GTP-U, le trafic contourne la 5G : mesures invalides.
#
# Usage : sudo -E ./check_path.sh
source "$(dirname "$0")/common.sh"
[[ $EUID -eq 0 ]] || die "à lancer avec sudo -E"
N=10
cap="$(mktemp)"
timeout 15 tcpdump -ni any -c $((N * 2)) 'udp port 2152' -w "$cap" >/dev/null 2>&1 &
tpid=$!
sleep 1
log "ping $RX_IP depuis l'UE ($UE_IP)"
ping -I "$UE_IP" -c "$N" -i 0.2 -W 2 "$RX_IP" | tail -2 || true
wait "$tpid" 2>/dev/null || true
gtp=$(tcpdump -nr "$cap" 2>/dev/null | wc -l)
rm -f "$cap"
if (( gtp >= N )); then
  log "OK : $gtp paquets GTP-U vus. Le trafic de l'UE traverse gNB -> UPF."
else
  log "ÉCHEC : seulement $gtp paquets GTP-U. Le trafic ne passe pas par la 5G."
  log "Voir : sudo -E ./setup_network.sh status"
  exit 1
fi
