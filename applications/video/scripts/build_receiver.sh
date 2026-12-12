#!/usr/bin/env bash
# Construit l'image Docker du récepteur vidéo (receiver.py + iperf3).
source "$(dirname "$0")/common.sh"
docker build -t "$RX_IMAGE" "$VIDEO_DIR"
log "Image $RX_IMAGE prête"
