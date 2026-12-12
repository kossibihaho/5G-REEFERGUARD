#!/usr/bin/env bash
# Essai E0 : enregistrement massif d'UE (nombre maximal d'UE UERANSIM enregistres).
# Usage : sudo ./run_e0.sh [paliers...]      exemple : sudo ./run_e0.sh 10 25 50
# Resultats : experiments/E0/runs/<date_heure>/ (parametres, journaux, mesures brutes).
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
RAN="$REPO/5g-network/ueransim"
UERANSIM="${UERANSIM:-/opt/UERANSIM/build}"
BASE_IMSI="${BASE_IMSI:-999700000010001}"
K="${K:-465B5CE8B199B49FAA5F0A2EE238A6BC}"
OPC="${OPC:-E8ED289DEBA952E4283B54E88E6183CA}"
TEMPO="${TEMPO:-100}"        # ms entre le demarrage de deux UE
TIMEOUT="${TIMEOUT:-600}"    # duree maximale d'un palier (s)
STABLE="${STABLE:-90}"       # arret si aucun nouvel UE pendant ce delai (s) ; > 5 x T3580 (16 s)
POLL="${POLL:-2}"            # intervalle de controle (s)
SETTLE="${SETTLE:-10}"       # duree de mesure en regime etabli apres le dernier UE (s)
AMF_LOG="${AMF_LOG:-/var/log/open5gs/amf.log}"
SMF_LOG="${SMF_LOG:-/var/log/open5gs/smf.log}"
UPF_LOG="${UPF_LOG:-/var/log/open5gs/upf.log}"
AMF_METRICS="${AMF_METRICS:-127.0.0.5}"
SMF_METRICS="${SMF_METRICS:-127.0.0.4}"
NS=ue-embb

[ "$(id -u)" -eq 0 ] || { echo "Lancer avec sudo." >&2; exit 1; }
PALIERS=("$@"); [ "${#PALIERS[@]}" -gt 0 ] || PALIERS=(10 25 50 100 200)
RUN="$(date +%Y%m%d_%H%M%S)"
OUT="$HERE/runs/$RUN"
mkdir -p "$OUT"
SAMPLER_PID=""

count() { grep -c "$2" "$1" 2>/dev/null || true; }

metric() {  # adresse nom_de_la_metrique
  curl -s --max-time 1 "http://$1:9090/metrics" 2>/dev/null \
    | awk -v m="$2" '$1 ~ "^" m {s += $NF} END {print s + 0}'
}

wait_for() {  # fichier motif delai
  local f="$1" p="$2" t="$3" i=0
  until grep -q "$p" "$f" 2>/dev/null; do
    sleep 1; i=$((i + 1))
    [ "$i" -lt "$t" ] || { echo "ECHEC : '$p' absent de $f apres ${t}s" >&2; tail -n 8 "$f" >&2; return 1; }
  done
}

sampler() {  # fichier : mesure CPU et RAM de la VM chaque seconde
  local u n s i io irq sirq st idle total pidle ptotal cpu mem load t0
  read -r _ u n s i io irq sirq st _ < /proc/stat
  pidle=$((i + io)); ptotal=$((u + n + s + i + io + irq + sirq + st))
  echo "t_s,cpu_pct,mem_utilisee_mo,charge_1min,amf_enregistres,smf_sessions" > "$1"
  t0=$(date +%s)
  while sleep 1; do
    read -r _ u n s i io irq sirq st _ < /proc/stat
    idle=$((i + io)); total=$((u + n + s + i + io + irq + sirq + st))
    cpu=$(( 100 * ( (total - ptotal) - (idle - pidle) ) / ( (total - ptotal) > 0 ? (total - ptotal) : 1 ) ))
    pidle=$idle; ptotal=$total
    mem=$(free -m | awk '/^Mem:/ {print $3}')
    load=$(cut -d' ' -f1 /proc/loadavg)
    echo "$(( $(date +%s) - t0 )),$cpu,$mem,$load,$(metric "$AMF_METRICS" fivegs_amffunction_rm_registeredsubnbr),$(metric "$SMF_METRICS" fivegs_smffunction_sm_sessionnbr)" >> "$1"
  done
}

cleanup() {
  [ -z "$SAMPLER_PID" ] || kill "$SAMPLER_PID" 2>/dev/null || true
  "$RAN/ran-start.sh" stop >/dev/null 2>&1 || true
}
trap cleanup EXIT

prepare_subscribers() {  # nombre maximal d'UE
  local max="$1" i imsi
  echo "Creation des abonnes (jusqu'a $max)..."
  for ((i = 0; i < max; i++)); do
    imsi=$(printf '%015d' $((BASE_IMSI + i)))
    open5gs-dbctl add_ue_with_apn "$imsi" "$K" "$OPC" internet >/dev/null 2>&1 || true
  done
}

restart_core() {
  systemctl restart open5gs-amfd open5gs-smfd open5gs-upfd
  sleep 5
  for s in open5gs-amfd open5gs-smfd open5gs-upfd; do
    systemctl is-active --quiet "$s" || { echo "ECHEC : $s inactif" >&2; exit 1; }
  done
}

# ---------- parametres de l'essai ----------
{
  echo "essai=E0 enregistrement massif d'UE"
  echo "date=$(date -Is)"
  echo "paliers=${PALIERS[*]}"
  echo "imsi_de_depart=$BASE_IMSI  tempo_ms=$TEMPO  delai_max_s=$TIMEOUT  stagnation_s=$STABLE"
  echo "hote=$(hostname)  noyau=$(uname -r)  vcpu=$(nproc)  ram_mo=$(free -m | awk '/^Mem:/ {print $2}')"
  echo "open5gs=$(dpkg-query -W -f='${Version}' open5gs 2>/dev/null || echo inconnu)"
  echo "ueransim=$(git -C /opt/UERANSIM rev-parse HEAD 2>/dev/null || echo inconnu)"
  echo "depot=$(git -C "$REPO" rev-parse --short HEAD 2>/dev/null || echo inconnu)"
} > "$OUT/parametres.txt"
echo "palier,ue_demandes,ue_enregistres,sessions_pdu,delai_dernier_ue_s,cause_arret,cpu_moy_pct,cpu_max_pct,mem_max_mo,rejets,amf_enregistres,smf_sessions,retransmissions,abandons" > "$OUT/resume.csv"

max=0; for p in "${PALIERS[@]}"; do [ "$p" -le "$max" ] || max="$p"; done
prepare_subscribers "$max"

for N in "${PALIERS[@]}"; do
  echo "=== Palier : $N UE ==="
  D="$OUT/palier_$N"; mkdir -p "$D"
  "$RAN/ran-start.sh" stop >/dev/null 2>&1 || true
  "$RAN/ran-netns.sh" up
  restart_core
  amf_offset=$(stat -c %s "$AMF_LOG" 2>/dev/null || echo 0)
  smf_offset=$(stat -c %s "$SMF_LOG" 2>/dev/null || echo 0)
  upf_offset=$(stat -c %s "$UPF_LOG" 2>/dev/null || echo 0)

  nohup "$UERANSIM/nr-gnb" -c "$RAN/config/gnb.yaml" > "$D/gnb.txt" 2>&1 &
  wait_for "$D/gnb.txt" "NG Setup procedure is successful" 30

  sampler "$D/ressources.csv" & SAMPLER_PID=$!
  t0=$(date +%s)
  ip netns exec "$NS" nohup "$UERANSIM/nr-ue" -c "$RAN/config/ue-embb.yaml" \
      -i "$BASE_IMSI" -n "$N" -t "$TEMPO" -r > "$D/ue.txt" 2>&1 &

  last_n=0; last_change=$t0; cause="complet"
  while :; do
    sleep "$POLL"; now=$(date +%s)
    pgrep -x nr-gnb >/dev/null || { cause="crash_gnb"; break; }
    pdu=$(count "$D/ue.txt" "PDU Session establishment is successful")
    if [ "$pdu" -gt "$last_n" ]; then last_n=$pdu; last_change=$now; fi
    [ "$pdu" -ge "$N" ] && { cause="complet"; break; }
    [ $((now - last_change)) -ge "$STABLE" ] && { cause="stagnation"; break; }
    [ $((now - t0)) -ge "$TIMEOUT" ] && { cause="delai_depasse"; break; }
  done
  delai=$((last_change - t0))
  sleep "$SETTLE"
  pgrep -x nr-gnb >/dev/null || { case "$cause" in *crash_gnb*) ;; *) cause="${cause}+crash_gnb" ;; esac; }
  case "$cause" in
    *crash_gnb*)
      dmesg 2>/dev/null | grep -iE "segfault|nr-gnb" | tail -5 > "$D/crash_dmesg.txt" || true
      echo "ATTENTION : le gNodeB s'est arrete pendant le palier (voir crash_dmesg.txt)" >&2 ;;
  esac

  reg=$(count "$D/ue.txt" "Initial Registration is successful")
  pdu=$(count "$D/ue.txt" "PDU Session establishment is successful")
  rej=$(grep -ci "reject" "$D/ue.txt" 2>/dev/null || true)
  retrans=$(grep -c "Retransmitting" "$D/ue.txt" 2>/dev/null || true)
  abandons=$(grep -c "no response from the network after 5 attempts" "$D/ue.txt" 2>/dev/null || true)
  curl -s --max-time 2 "http://$AMF_METRICS:9090/metrics" > "$D/metriques_amf.txt" 2>/dev/null || true
  curl -s --max-time 2 "http://$SMF_METRICS:9090/metrics" > "$D/metriques_smf.txt" 2>/dev/null || true
  amf_reg=$(metric "$AMF_METRICS" fivegs_amffunction_rm_registeredsubnbr)
  smf_ses=$(metric "$SMF_METRICS" fivegs_smffunction_sm_sessionnbr)
  set +e
  rss_ue=$(ps -C nr-ue -o rss= | awk '{s += $1} END {printf "%.0f", s / 1024}')
  rss_gnb=$(ps -C nr-gnb -o rss= | awk '{s += $1} END {printf "%.0f", s / 1024}')
  set -e

  kill "$SAMPLER_PID" 2>/dev/null || true; SAMPLER_PID=""
  tail -c +$((amf_offset + 1)) "$AMF_LOG" > "$D/amf_extrait.txt" 2>/dev/null || true
  tail -c +$((smf_offset + 1)) "$SMF_LOG" > "$D/smf_extrait.txt" 2>/dev/null || true
  tail -c +$((upf_offset + 1)) "$UPF_LOG" > "$D/upf_extrait.txt" 2>/dev/null || true
  "$RAN/ran-start.sh" stop >/dev/null 2>&1 || true

  stats=$(awk -F, 'NR > 1 {s += $2; n++; if ($2 > c) c = $2; if ($3 > m) m = $3} END {printf "%.0f,%d,%d", (n ? s / n : 0), c, m}' "$D/ressources.csv")
  cpu_moy=${stats%%,*}; rest=${stats#*,}; cpu_max=${rest%%,*}; mem_max=${rest#*,}
  {
    echo "palier=$N  ue_enregistres=$reg  sessions_pdu=$pdu  cause_arret=$cause"
    echo "delai_jusqu_au_dernier_ue_s=$delai  rejets=$rej  retransmissions_t3580=$retrans  abandons=$abandons"
    echo "cpu_moyen_pct=$cpu_moy  cpu_max_pct=$cpu_max  mem_max_mo=$mem_max"
    echo "memoire_nr-ue_mo=$rss_ue  memoire_nr-gnb_mo=$rss_gnb"
    echo "coeur_amf_enregistres=$amf_reg  coeur_smf_sessions=$smf_ses"
  } > "$D/resultat.txt"
  echo "$N,$N,$reg,$pdu,$delai,$cause,$cpu_moy,$cpu_max,$mem_max,$rej,$amf_reg,$smf_ses,$retrans,$abandons" >> "$OUT/resume.csv"
  cat "$D/resultat.txt"
done

echo; echo "Resume : $OUT/resume.csv"; column -s, -t "$OUT/resume.csv" 2>/dev/null || cat "$OUT/resume.csv"
