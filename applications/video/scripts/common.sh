#!/usr/bin/env bash
# Fonctions et paramètres partagés par les scripts de la partie 5.
# shellcheck disable=SC1091
set -euo pipefail

VIDEO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CAMERAS_CSV="${CAMERAS_CSV:-$VIDEO_DIR/config/cameras.csv}"
VIDEOS_DIR="${VIDEOS_DIR:-$VIDEO_DIR/videos}"
RESULTS_DIR="${RESULTS_DIR:-$VIDEO_DIR/results}"
source "$VIDEO_DIR/config/network.env"

# LOCAL=1 : tout passe par 127.0.0.1, SANS le réseau 5G ni Docker.
# Sert uniquement à vérifier les scripts ; les résultats ne sont pas des mesures 5G.
LOCAL="${LOCAL:-0}"
if [[ "$LOCAL" == "1" ]]; then
  RX_IP=127.0.0.1
fi

log()  { echo "[$(date +%H:%M:%S)] $*" >&2; }
die()  { log "ERREUR : $*"; exit 1; }

# Exécute une commande dans l'espace de noms de l'UE eMBB (ou directement en LOCAL)
in_ue() {
  if [[ "$LOCAL" == "1" ]]; then "$@"; else sudo ip netns exec "$UE_NS" "$@"; fi
}

# Adresse actuelle de l'UE eMBB (10.45.0.x), lue dans son espace de noms
ue_ip() {
  [[ "$LOCAL" == "1" ]] && { echo 127.0.0.1; return; }
  sudo ip netns exec "$UE_NS" ip -4 -o addr show "$UE_IF" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -1
}

# Vérifie que l'UE eMBB et le réseau de données sont prêts
require_5g() {
  [[ "$LOCAL" == "1" ]] && return 0
  sudo -n true 2>/dev/null || die "sudo sans mot de passe requis : lancer 'sudo -v' avant"
  [[ -n "$(ue_ip)" ]] || die "pas d'adresse sur $UE_IF dans $UE_NS : lancer 'sudo 5g-network/ueransim/ran-start.sh start' (partie 3)"
  docker network inspect "$DN_NET" >/dev/null 2>&1 || die "réseau Docker $DN_NET absent : rôle Ansible dn5g (ran.yml)"
  docker image inspect "$RX_IMAGE" >/dev/null 2>&1 || die "image $RX_IMAGE absente : lancer ./build_receiver.sh"
}

# Lance le récepteur (conteneur sur dn-5g, ou processus local en LOCAL=1).
# Usage : rx_run DOSSIER_SORTIE ARGS_RECEIVER...   (les chemins /out désignent DOSSIER_SORTIE)
rx_run() {
  local out="$1"; shift
  if [[ "$LOCAL" == "1" ]]; then
    python3 "$VIDEO_DIR/receiver.py" "${@//\/out/$out}"
  else
    docker run --rm --name "$RX_CONTAINER" --network "$DN_NET" --ip "$RX_IP" -p "$METRICS_PORT:$METRICS_PORT" \
      -u "$(id -u):$(id -g)" -v "$out:/out" "$RX_IMAGE" "$@"
  fi
}

# Lance une commande quelconque dans un conteneur à l'adresse du récepteur (ex. iperf3 -s)
rx_exec() {
  if [[ "$LOCAL" == "1" ]]; then "$@"; else
    docker run --rm --name "$RX_CONTAINER-iperf" --network "$DN_NET" --ip "$RX_IP" \
      --entrypoint "$1" "$RX_IMAGE" "${@:2}"
  fi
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
