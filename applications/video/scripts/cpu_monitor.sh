#!/usr/bin/env bash
# Enregistre chaque seconde l'utilisation CPU et mémoire de la VM.
# Sert à séparer les limites de la VM de celles du réseau simulé.
# Usage : ./cpu_monitor.sh FICHIER_CSV   (s'arrête avec SIGTERM)
OUT="${1:?Usage : $0 FICHIER_CSV}"
echo "t_s,cpu_pct,load1,mem_used_pct" >"$OUT"
read -r _ a b c d e f g _ </proc/stat
prev_idle=$((d + e)); prev_total=$((a + b + c + d + e + f + g)); t=0
trap 'exit 0' TERM INT
while sleep 1; do
  t=$((t + 1))
  read -r _ a b c d e f g _ </proc/stat
  idle=$((d + e)); total=$((a + b + c + d + e + f + g))
  dt=$((total - prev_total)); di=$((idle - prev_idle))
  cpu=$(( dt > 0 ? (100 * (dt - di)) / dt : 0 ))
  prev_idle=$idle; prev_total=$total
  load=$(cut -d' ' -f1 /proc/loadavg)
  mem=$(awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{printf "%d", 100*(t-a)/t}' /proc/meminfo)
  echo "$t,$cpu,$load,$mem" >>"$OUT"
done
