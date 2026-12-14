#!/usr/bin/env bash
# Regles Linux tc de l'essai E4 (controle du trafic de la VM, hors slicing 3GPP).
# Un goulot d'etranglement partage est cree sur le trafic MONTANT (UE vers reseau de
# donnees), a la sortie du pont Docker. Deux politiques sont comparees :
#   shared : une seule file d'attente pour tout le trafic
#   prio   : MIoT (source 10.46.0.0/16) prioritaire avec un debit garanti, eMBB le reste
# Usage : sudo ./tc-e4.sh shared|prio|off|status
set -euo pipefail

RATE="${RATE:-10}"           # debit total du goulot (Mbit/s)
IOT_RATE="${IOT_RATE:-2}"    # debit garanti a la classe MIoT en mode prio (Mbit/s)
QLEN="${QLEN:-100}"          # taille des files d'attente (paquets)
IOT_NET="${IOT_NET:-10.46.0.0/16}"
DN_GW="${DN_GW:-$(docker network inspect -f '{{(index .IPAM.Config 0).Gateway}}' dn-5g 2>/dev/null || echo 172.30.0.1)}"  # trafic emis par la VM (backend, tests) : hors goulot

if [ -z "${IFACE:-}" ]; then
  id="$(docker inspect -f '{{.Id}}' dn-5g 2>/dev/null | cut -c1-12 || true)"
  [ -n "$id" ] || { echo "Reseau Docker dn-5g introuvable : definir IFACE=<pont>" >&2; exit 1; }
  IFACE="br-$id"
fi
ip link show "$IFACE" >/dev/null 2>&1 || { echo "Interface $IFACE introuvable" >&2; exit 1; }

clear_qdisc() { tc qdisc del dev "$IFACE" root 2>/dev/null || true; }
# Le goulot ne doit limiter que le trafic montant des UE (sources 10.45/10.46).
# Le trafic emis par la VM elle-meme (acquittements du backend MQTT, tests) passe a cote.
exempt_gw() {
  tc class add dev "$IFACE" parent 1: classid 1:30 htb rate 1gbit ceil 1gbit quantum 1514
  tc filter add dev "$IFACE" parent 1: protocol ip prio 3 u32 match ip src "$DN_GW/32" flowid 1:30
}

case "${1:-}" in
  off)
    clear_qdisc
    echo "tc : aucune regle sur $IFACE" ;;
  shared)
    clear_qdisc
    tc qdisc add dev "$IFACE" root handle 1: htb default 20
    exempt_gw
    tc class add dev "$IFACE" parent 1: classid 1:20 htb rate "${RATE}mbit" ceil "${RATE}mbit"
    tc qdisc add dev "$IFACE" parent 1:20 handle 20: pfifo limit "$QLEN"
    echo "tc : goulot partage ${RATE} Mbit/s sur $IFACE (une seule file)" ;;
  prio)
    clear_qdisc
    other=$(awk -v r="$RATE" -v i="$IOT_RATE" 'BEGIN {print r - i}')   # debits decimaux acceptes (ex. 1.5)
    awk -v o="$other" 'BEGIN {exit !(o > 0)}' || { echo "IOT_RATE doit etre inferieur a RATE" >&2; exit 1; }
    tc qdisc add dev "$IFACE" root handle 1: htb default 20
    exempt_gw
    tc class add dev "$IFACE" parent 1: classid 1:1 htb rate "${RATE}mbit" ceil "${RATE}mbit"
    tc class add dev "$IFACE" parent 1:1 classid 1:10 htb rate "${IOT_RATE}mbit" ceil "${RATE}mbit" prio 0
    tc class add dev "$IFACE" parent 1:1 classid 1:20 htb rate "${other}mbit" ceil "${RATE}mbit" prio 1
    tc qdisc add dev "$IFACE" parent 1:10 handle 10: pfifo limit "$QLEN"
    tc qdisc add dev "$IFACE" parent 1:20 handle 20: pfifo limit "$QLEN"
    tc filter add dev "$IFACE" parent 1: protocol ip prio 1 u32 match ip src "$IOT_NET" flowid 1:10
    tc filter add dev "$IFACE" parent 1: protocol arp prio 2 u32 match u32 0 0 flowid 1:10
    echo "tc : priorite MIoT (${IOT_RATE} Mbit/s garantis, jusqu'a ${RATE}) sur $IFACE ; eMBB : ${other} Mbit/s garantis" ;;
  status)
    echo "=== $IFACE"
    tc -s qdisc show dev "$IFACE"
    tc -s class show dev "$IFACE"
    tc filter show dev "$IFACE" ;;
  *)
    echo "Usage : $0 shared|prio|off|status   (variables : RATE IOT_RATE QLEN IFACE)" >&2
    exit 1 ;;
esac
