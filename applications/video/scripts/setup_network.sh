#!/usr/bin/env bash
# Prépare le chemin réseau du trafic vidéo : UE eMBB -> gNB -> GTP-U -> UPF -> récepteur.
#
# Usage : sudo -E ./setup_network.sh up|down|status
#
# Pourquoi un netns ? Toute la plateforme tourne sur UNE seule VM. Si le récepteur
# écoute sur une adresse locale (ex. 10.45.0.1 sur ogstun), le noyau livre les paquets
# directement par la boucle locale : ils ne passent JAMAIS par le tunnel 5G.
# On place donc le récepteur dans un espace de noms réseau séparé (video-rx, 10.200.0.2)
# et on force, par une règle de routage, le trafic émis depuis l'adresse de l'UE vers
# uesimtun0. Les paquets montants traversent alors UERANSIM, le GTP-U et l'UPF.
#
# Sens mesuré : montant (caméra -> réseau), comme une vraie caméra IP.
# Le retour (accusés TCP d'iPerf3) revient directement à la VM ; il n'est pas mesuré.
#
# NB : ce script touche au routage de la VM. À valider avec le membre 3 (UERANSIM).
source "$(dirname "$0")/common.sh"
[[ "$LOCAL" == "1" ]] && die "setup_network.sh n'a pas de sens en mode LOCAL=1"

VETH_HOST=vrx-host
VETH_NS=vrx-ns

up() {
  ip link show "$UE_IF" >/dev/null 2>&1 || die "$UE_IF absent : lancer d'abord l'UE eMBB (nr-ue -c ue-embb.yaml)"
  ip link show "$UPF_IF" >/dev/null 2>&1 || die "$UPF_IF absent : l'UPF Open5GS est-il démarré ?"
  log "UE eMBB : $UE_IF $UE_IP ; UPF : $UPF_IF $UPF_IP ; récepteur : $RX_NS $RX_IP"

  ip netns list | grep -qw "$RX_NS" || ip netns add "$RX_NS"
  if ! ip link show "$VETH_HOST" >/dev/null 2>&1; then
    ip link add "$VETH_HOST" type veth peer name "$VETH_NS"
    ip link set "$VETH_NS" netns "$RX_NS"
    ip addr add "$RX_HOST_IP/24" dev "$VETH_HOST"
    ip link set "$VETH_HOST" up
    ip netns exec "$RX_NS" ip addr add "$RX_IP/24" dev "$VETH_NS"
    ip netns exec "$RX_NS" ip link set "$VETH_NS" up
    ip netns exec "$RX_NS" ip link set lo up
    ip netns exec "$RX_NS" ip route add default via "$RX_HOST_IP"
  fi

  # Trafic émis localement depuis l'UE vers le récepteur -> tunnel 5G
  ip route replace "$RX_SUBNET" dev "$UE_IF" table "$RT_TABLE"
  ip rule show | grep -q "lookup $RT_TABLE" || \
    ip rule add from "$UE_IP" to "$RX_SUBNET" iif lo lookup "$RT_TABLE" priority 1000

  # Après l'UPF, les paquets sortent d'ogstun avec une source (10.45.0.x) qui est aussi
  # une adresse locale de la VM (uesimtun0) : il faut les accepter.
  sysctl -qw net.ipv4.ip_forward=1
  sysctl -qw "net.ipv4.conf.$UPF_IF.accept_local=1"
  sysctl -qw "net.ipv4.conf.$UPF_IF.rp_filter=0"
  sysctl -qw "net.ipv4.conf.$UE_IF.rp_filter=0"
  sysctl -qw net.ipv4.conf.all.rp_filter=0

  # Pas de NAT entre l'UE et le récepteur (le NAT Open5GS reste pour Internet)
  iptables -t nat -C POSTROUTING -s 10.45.0.0/16 -d "$RX_SUBNET" -j RETURN 2>/dev/null || \
    iptables -t nat -I POSTROUTING 1 -s 10.45.0.0/16 -d "$RX_SUBNET" -j RETURN
  iptables -C FORWARD -d "$RX_SUBNET" -j ACCEPT 2>/dev/null || iptables -I FORWARD 1 -d "$RX_SUBNET" -j ACCEPT
  iptables -C FORWARD -s "$RX_SUBNET" -j ACCEPT 2>/dev/null || iptables -I FORWARD 1 -s "$RX_SUBNET" -j ACCEPT
  log "Chemin prêt. Vérifier avec : sudo -E ./check_path.sh"
}

down() {
  ip rule del from "$UE_IP" to "$RX_SUBNET" iif lo lookup "$RT_TABLE" 2>/dev/null || true
  ip route flush table "$RT_TABLE" 2>/dev/null || true
  iptables -t nat -D POSTROUTING -s 10.45.0.0/16 -d "$RX_SUBNET" -j RETURN 2>/dev/null || true
  iptables -D FORWARD -d "$RX_SUBNET" -j ACCEPT 2>/dev/null || true
  iptables -D FORWARD -s "$RX_SUBNET" -j ACCEPT 2>/dev/null || true
  ip link del "$VETH_HOST" 2>/dev/null || true
  ip netns del "$RX_NS" 2>/dev/null || true
  log "Chemin vidéo supprimé"
}

status() {
  echo "--- UE $UE_IF";      ip -4 addr show "$UE_IF" 2>/dev/null || echo absent
  echo "--- règles";         ip rule show | grep "$RT_TABLE" || echo aucune
  echo "--- table $RT_TABLE"; ip route show table "$RT_TABLE" 2>/dev/null || true
  echo "--- netns $RX_NS";   ip netns exec "$RX_NS" ip -4 addr show 2>/dev/null || echo absent
  echo "--- route vers $RX_IP depuis l'UE"; ip route get "$RX_IP" from "$UE_IP" iif lo 2>/dev/null || ip route get "$RX_IP" from "$UE_IP" || true
}

[[ $EUID -eq 0 ]] || die "à lancer avec sudo -E"
case "${1:-}" in
  up) up ;; down) down ;; status) status ;;
  *) echo "Usage : sudo -E $0 up|down|status"; exit 1 ;;
esac
