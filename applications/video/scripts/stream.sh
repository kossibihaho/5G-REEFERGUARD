#!/usr/bin/env bash
# Envoie N flux vidéo (un par caméra) depuis l'UE eMBB vers le récepteur.
#
# Usage : ./stream.sh N DUREE_S [DOSSIER_LOGS]
#   LIVE=1 : encode en direct (charge CPU élevée) au lieu d'envoyer les vidéos préparées.
#
# Transport : MPEG-TS sur UDP, 7 paquets TS par datagramme (1316 octets).
# L'émission est liée à l'adresse de l'UE (localaddr), donc routée vers uesimtun0.
source "$(dirname "$0")/common.sh"

N="${1:?Usage : $0 N DUREE_S [DOSSIER_LOGS]}"
DUR="${2:?Usage : $0 N DUREE_S [DOSSIER_LOGS]}"
LOGS="${3:-/tmp/video-stream}"
LIVE="${LIVE:-0}"
mkdir -p "$LOGS"

pids=()
trap 'kill "${pids[@]}" 2>/dev/null || true' INT TERM
while IFS=, read -r id zone desc res fps kbps codec port; do
  url="udp://$RX_IP:$port?pkt_size=1316"
  [[ "$LOCAL" != "1" ]] && url="$url&localaddr=$UE_IP"
  if [[ "$LIVE" == "1" ]]; then
    gop=$((fps * 2))
    input=(-re -f lavfi -i "testsrc2=size=$res:rate=$fps")
    codec_args=(-vf "noise=alls=12:allf=t" -c:v libx264 -preset veryfast -tune zerolatency
                -g "$gop" -keyint_min "$gop" -sc_threshold 0 -b:v "${kbps}k" -minrate "${kbps}k"
                -maxrate "${kbps}k" -bufsize "$((kbps / 2))k" -x264-params nal-hrd=cbr
                -muxrate "$((kbps * 11 / 10))k")
  else
    src="$VIDEOS_DIR/$id.ts"
    [[ -f "$src" ]] || die "$src absent : lancer d'abord ./prepare_videos.sh"
    input=(-re -stream_loop -1 -i "$src")
    codec_args=(-c copy)
  fi
  log "Flux $id ($zone, $res, ${kbps} kbit/s) -> $RX_IP:$port"
  ffmpeg -nostdin -hide_banner -loglevel warning "${input[@]}" -t "$DUR" "${codec_args[@]}" \
         -f mpegts "$url" >"$LOGS/ffmpeg_$id.log" 2>&1 &
  pids+=($!)
done < <(cameras "$N")

(( ${#pids[@]} == N )) || log "Attention : seulement ${#pids[@]} caméras dans $CAMERAS_CSV"
rc=0
for p in "${pids[@]}"; do wait "$p" || rc=1; done
(( rc == 0 )) && log "Flux terminés" || log "Au moins un ffmpeg a échoué : voir $LOGS/ffmpeg_*.log"
exit $rc
