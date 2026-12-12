#!/usr/bin/env bash
# Prépare une vidéo de test MPEG-TS par caméra (encodage H.264 à débit constant).
#
# Usage : ./prepare_videos.sh [DUREE_S] [SOURCE]
#   DUREE_S : durée de chaque vidéo (défaut 60 s ; elles sont lues en boucle)
#   SOURCE  : vidéo réelle optionnelle (ex. séquence de surveillance libre de droits).
#             Sans SOURCE, on utilise la mire synthétique FFmpeg testsrc2 + bruit,
#             ce qui rend les essais 100 % reproductibles.
#
# L'encodage est fait UNE fois ici ; pendant les essais les flux sont envoyés sans
# ré-encodage (-c copy). Ainsi le CPU de la VM n'est pas saturé par 4 ou 8 encodeurs,
# et on distingue les limites de la VM de celles du réseau simulé.
source "$(dirname "$0")/common.sh"

DUR="${1:-60}"
SRC="${2:-}"
mkdir -p "$VIDEOS_DIR"

cameras 99 | while IFS=, read -r id zone desc res fps kbps codec port; do
  out="$VIDEOS_DIR/$id.ts"
  gop=$((fps * 2))
  label="drawtext=text='$id - $zone':x=20:y=20:fontsize=32:fontcolor=white:box=1:boxcolor=black@0.5"
  if [[ -n "$SRC" ]]; then
    input=(-stream_loop -1 -i "$SRC")
    vf="scale=${res/x/:},fps=$fps"
  else
    input=(-f lavfi -i "testsrc2=size=$res:rate=$fps")
    vf="noise=alls=12:allf=t"
  fi
  enc=(-c:v libx264 -preset veryfast -tune zerolatency -profile:v main -pix_fmt yuv420p
       -g "$gop" -keyint_min "$gop" -sc_threshold 0
       -b:v "${kbps}k" -minrate "${kbps}k" -maxrate "${kbps}k" -bufsize "$((kbps / 2))k"
       -x264-params nal-hrd=cbr -an -f mpegts -muxrate "$((kbps * 11 / 10))k")
  log "Encodage $id ($zone) : $res @ ${fps} i/s, ${kbps} kbit/s, $codec -> $out"
  if ! ffmpeg -nostdin -y -loglevel error "${input[@]}" -t "$DUR" -vf "$vf,$label" "${enc[@]}" "$out" 2>/dev/null; then
    # drawtext indisponible (pas de police) : on encode sans l'étiquette
    ffmpeg -nostdin -y -loglevel error "${input[@]}" -t "$DUR" -vf "$vf" "${enc[@]}" "$out"
  fi
done
log "Vidéos prêtes dans $VIDEOS_DIR"
