#!/usr/bin/env bash
# Fonctions et paramètres partagés par les scripts de la partie 5.
# shellcheck disable=SC1091
set -euo pipefail

VIDEO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CAMERAS_CSV="${CAMERAS_CSV:-$VIDEO_DIR/config/cameras.csv}"
VIDEOS_DIR="${VIDEOS_DIR:-$VIDEO_DIR/videos}"
RESULTS_DIR="${RESULTS_DIR:-$VIDEO_DIR/results}"
source "$VIDEO_DIR/config/network.env"

# LOCAL=1 : tout passe par 127.0.0.1, SANS le réseau 5G.
# Sert uniquement à vérifier les scripts ; les résultats ne sont pas des mesures 5G.
LOCAL="${LOCAL:-0}"
if [[ "$LOCAL" == "1" ]]; then
  RX_IP=127.0.0.1
  UE_IP=127.0.0.1
else
  # Adresse réelle de l'UE eMBB si l'interface existe
  if ip -4 addr show "$UE_IF" >/dev/null 2>&1; then
    UE_IP="$(ip -4 -o addr show "$UE_IF" | awk '{print $4}' | cut -d/ -f1 | head -1)"
  fi
fi

log()  { echo "[$(date +%H:%M:%S)] $*" >&2; }
die()  { log "ERREUR : $*"; exit 1; }

# Exécute une commande dans le netns du récepteur (ou directement en mode LOCAL)
in_rx_ns() {
  if [[ "$LOCAL" == "1" ]]; then "$@"; else sudo ip netns exec "$RX_NS" "$@"; fi
}

# Affiche les N premières caméras du CSV : id zone desc resolution fps kbps codec port
cameras() {
  local n="$1"
  grep -v '^\s*#' "$CAMERAS_CSV" | grep -v '^\s*$' | head -n "$n"
}

# Débit vidéo cumulé (kbit/s) des N premières caméras
total_kbps() {
  cameras "$1" | awk -F, '{s+=$6} END {print s+0}'
}

# Liste "cam1:5001,cam2:5002" pour le récepteur
streams_spec() {
  cameras "$1" | awk -F, '{printf "%s%s:%s", (NR>1?",":""), $1, $8}'
}
