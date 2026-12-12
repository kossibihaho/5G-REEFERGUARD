#!/usr/bin/env bash
# Lance un scénario de test eMBB complet et range les résultats.
#
# Usage : ./run_scenario.sh SCENARIO [DUREE_S] [REPETITIONS]
#   SCENARIO : s1 (1 flux) | s2 (2 flux) | s4 (4 flux) | s8 (8 flux) | coex (4 flux + MIoT)
#   DUREE_S  : durée de chaque essai (défaut 60)
#   REPETITIONS : nombre de répétitions (défaut 3)
#
# Variables utiles :
#   TAG=tc          étiquette ajoutée au dossier (ex. pour l'expérience E4 : shared, slice, tc)
#   MIOT_CMD="..."  commande qui lance les agents MIoT pour le scénario coex
#                   ex. MIOT_CMD="cd ../../iot && ./run_agents.sh 20 1 60"
#   LIVE=1          encodage en direct au lieu des vidéos préparées
#   LOCAL=1         test des scripts sur 127.0.0.1, SANS 5G (résultats non valables)
#
# Chaque répétition comporte deux phases successives :
#   A. les flux vidéo FFmpeg + le récepteur (débit, pertes estimées, interruptions)
#   B. iPerf3 UDP au même débit cumulé (pertes et gigue de référence)
source "$(dirname "$0")/common.sh"
SCRIPTS="$VIDEO_DIR/scripts"

SC="${1:?Usage : $0 s1|s2|s4|s8|coex [DUREE_S] [REPETITIONS]}"
DUR="${2:-60}"
REPS="${3:-3}"
case "$SC" in
  s1) N=1 ;; s2) N=2 ;; s4) N=4 ;; s8) N=8 ;; coex) N=4 ;;
  *) die "scénario inconnu : $SC" ;;
esac
[[ "$SC" == "coex" && -z "${MIOT_CMD:-}" ]] && die "coex : définir MIOT_CMD (commande qui lance les agents MIoT)"

if [[ "$LOCAL" != "1" ]]; then
  ip netns list | grep -qw "$RX_NS" || die "netns $RX_NS absent : sudo -E ./setup_network.sh up"
  sudo -n true 2>/dev/null || die "sudo sans mot de passe requis (ou lancer : sudo -v avant)"
fi

KBPS=$(total_kbps "$N")
IPERF_RATE="$(( KBPS * 11 / 10 ))K"     # + ~10 % d'en-têtes MPEG-TS (muxrate)
STAMP=$(date +%Y%m%d_%H%M%S)
OUT="$RESULTS_DIR/${STAMP}_${SC}${TAG:+_$TAG}"
mkdir -p "$OUT"

# Paramètres de l'essai (pour la reproductibilité)
{
  echo "scenario=$SC"; echo "tag=${TAG:-}"; echo "nb_flux=$N"; echo "duree_s=$DUR"; echo "repetitions=$REPS"
  echo "debit_video_kbps=$KBPS"; echo "debit_iperf=$IPERF_RATE"; echo "mode_local=$LOCAL"; echo "live=${LIVE:-0}"
  echo "ue_if=$UE_IF"; echo "ue_ip=$UE_IP"; echo "rx_ip=$RX_IP"; echo "gap_ms=$GAP_MS"
  echo "date=$(date -Is)"; echo "hote=$(hostname)"; echo "noyau=$(uname -r)"; echo "cpus=$(nproc)"
  echo "commit=$(git -C "$VIDEO_DIR" rev-parse --short HEAD 2>/dev/null || echo inconnu)"
  echo "miot_cmd=${MIOT_CMD:-}"
} >"$OUT/params.txt"
cameras "$N" >"$OUT/cameras.csv"
log "Scénario $SC : $N flux, $KBPS kbit/s vidéo, ${DUR}s x $REPS -> $OUT"

miot_pid=""
cleanup() { [[ -n "$miot_pid" ]] && kill -- -"$miot_pid" 2>/dev/null || true; }
trap cleanup EXIT

for r in $(seq 1 "$REPS"); do
  R="$OUT/rep$r"; mkdir -p "$R"
  log "=== Répétition $r/$REPS"

  if [[ "$SC" == "coex" ]]; then
    log "Démarrage du trafic MIoT : $MIOT_CMD"
    setsid bash -c "$MIOT_CMD" >"$R/miot.log" 2>&1 &
    miot_pid=$!
    sleep 3
  fi

  # Phase A : vidéo
  "$SCRIPTS/cpu_monitor.sh" "$R/cpu_video.csv" & cpu_pid=$!
  in_rx_ns python3 "$VIDEO_DIR/receiver.py" --bind "$RX_IP" --streams "$(streams_spec "$N")" \
      --metrics-port "$METRICS_PORT" --gap-ms "$GAP_MS" --duration $((DUR + 4)) \
      --csv "$R/receiver.csv" --summary "$R/receiver_summary.json" >"$R/receiver.log" 2>&1 &
  rx_pid=$!
  sleep 2
  "$SCRIPTS/stream.sh" "$N" "$DUR" "$R" || true
  wait "$rx_pid" || log "le récepteur a échoué : voir $R/receiver.log"
  kill "$cpu_pid" 2>/dev/null; wait "$cpu_pid" 2>/dev/null || true
  [[ "$LOCAL" != "1" ]] && sudo chown "$(id -u):$(id -g)" "$R"/receiver* 2>/dev/null || true
  sleep 3

  # Phase B : iPerf3 UDP au même débit
  "$SCRIPTS/cpu_monitor.sh" "$R/cpu_iperf.csv" & cpu_pid=$!
  "$SCRIPTS/iperf_udp.sh" "$IPERF_RATE" "$DUR" "$R/iperf_udp.json" | tee "$R/iperf.txt" || true
  kill "$cpu_pid" 2>/dev/null; wait "$cpu_pid" 2>/dev/null || true

  if [[ -n "$miot_pid" ]]; then kill -- -"$miot_pid" 2>/dev/null || true; miot_pid=""; fi
  sleep 3
done

python3 "$SCRIPTS/summarize.py" "$OUT"
log "Résultats : $OUT"
