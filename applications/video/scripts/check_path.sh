#!/usr/bin/env bash
# Vérifie que le trafic de l'UE eMBB passe VRAIMENT par le réseau 5G simulé.
# Envoie des pings depuis l'espace de noms ue-embb vers la passerelle du réseau de
# données (172.30.0.1) et compte les paquets GTP-U (UDP 2152) capturés pendant ce temps.
# Sans GTP-U, le trafic contourne la 5G : les mesures ne seraient pas valables.
#
# Usage : ./check_path.sh   (demande sudo)
source "$(dirname "$0")/common.sh"
UE_IP="$(ue_ip)"
[[ -n "$UE_IP" ]] || die "pas d'adresse sur $UE_IF dans $UE_NS : lancer sudo $VIDEO_DIR/../../5g-network/ueransim/ran-start.sh start (partie 3)"
N=10
cap="$(sudo mktemp --suffix=.pcap)"   # root (fs.protected_regular) et extension .pcap (profil AppArmor de tcpdump)
sudo timeout 15 tcpdump -ni any -c $((N * 2)) 'udp port 2152' -w "$cap" >/dev/null 2>&1 &
tpid=$!
sleep 1
log "ping $DN_GW depuis $UE_NS ($UE_IP)"
in_ue ping -c "$N" -i 0.2 -W 2 "$DN_GW" | tail -2 || true
wait "$tpid" 2>/dev/null || true
gtp=$(sudo tcpdump -nr "$cap" 2>/dev/null | wc -l || true)
sudo rm -f "$cap"
if (( gtp >= N )); then
  log "OK : $gtp paquets GTP-U vus. Le trafic de l'UE traverse gNodeB -> UPF."
else
  log "ÉCHEC : seulement $gtp paquets GTP-U. Le trafic ne passe pas par la 5G."
  exit 1
fi
