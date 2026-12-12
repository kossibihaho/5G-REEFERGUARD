#!/usr/bin/env bash
# Mesure de référence des pertes : iPerf3 en UDP, de l'UE vers le récepteur.
#
# Usage : ./iperf_udp.sh DEBIT DUREE_S [FICHIER_JSON]
#   DEBIT : ex. 2M, 9.5M, 20M (on utilise le débit cumulé des caméras du scénario)
# Taille des datagrammes : 1316 octets, comme les flux vidéo.
source "$(dirname "$0")/common.sh"

RATE="${1:?Usage : $0 DEBIT DUREE_S [FICHIER_JSON]}"
DUR="${2:?Usage : $0 DEBIT DUREE_S [FICHIER_JSON]}"
OUT="${3:-/tmp/iperf_udp.json}"

in_rx_ns iperf3 -s -1 -B "$RX_IP" -p "$IPERF_PORT" >/dev/null 2>&1 &
spid=$!
sleep 1
log "iPerf3 UDP $RATE pendant ${DUR}s : $UE_IP -> $RX_IP:$IPERF_PORT"
iperf3 -c "$RX_IP" -B "$UE_IP" -p "$IPERF_PORT" -u -b "$RATE" -l 1316 -t "$DUR" \
       --get-server-output -J >"$OUT" || log "iperf3 a échoué (voir $OUT)"
wait "$spid" 2>/dev/null || true
python3 - "$OUT" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
if "error" in d:
    sys.exit("iperf3 : " + d["error"])
s = d["end"]["sum"]
print(f"débit {s['bits_per_second']/1e6:.2f} Mbit/s | pertes {s['lost_packets']}/{s['packets']} "
      f"({s['lost_percent']:.3f} %) | gigue {s['jitter_ms']:.3f} ms")
PY
