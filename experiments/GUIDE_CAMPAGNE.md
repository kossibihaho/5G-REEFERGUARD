# Guide : captures du rapport et campagne de tests complète (E0 à E4)

Une seule séance, dans l’ordre. La campagne finale du 19/12/2026 a été faite avec **une seule répétition par essai** (`REP=1`, environ 1 h 15). Le plan d’évaluation en prévoit trois (`REP=3`, environ 3 h).

Le protocole suit le chapitre 4 du rapport : goulot de **10 Mbit/s**, **E3 en trois phases**, **E4 avec les configurations A, B et C**. J'ajoute la mesure du **délai de livraison MQTT** : comme MQTT passe par TCP, la livraison reste à 100 %. C'est le délai qui montre l'effet de la priorité.

Captures : PNG dans un dossier `captures/`, sous le nom indiqué. Terminal large (au moins 120 colonnes), recadré sur l'essentiel. Schémas et graphiques : rien à capturer, je les fais à partir des résultats.

---

# Partie A : préparation et captures fonctionnelles

## A0. Sur l'hôte Windows

**C01_terraform_plan.png** (nouvelle, CA-01)
```powershell
cd <dossier du dépôt>\infrastructure\terraform
terraform plan
```
À voir : « No changes. Your infrastructure matches the configuration. » Ne lancez **pas** `terraform apply`.

**C15_vbox_vtx.png** (fig. 27) : ouvrez `%USERPROFILE%\VirtualBox VMs\REEFERGUARD-VM01\Logs\VBox.log` et cherchez `VT-x` ou `HM:`. Capturez la ligne qui montre que VirtualBox utilise VT-x. Si un ancien journal (`VBox.log.1` à `.3`) contient encore `NEM`, faites aussi **C15b_vbox_nem.png** (« avant »).

## A1. Ouvrir la session sur la VM (terminal 1)
```bash
ssh <utilisateur>@192.168.56.10
cd ~/5G-REEFERGUARD && git pull
export REPO=~/5G-REEFERGUARD
export DBPW='<mot de passe PostgreSQL>'
export MQPW='<mot de passe MQTT>'
export REP=1      # campagne du 19/12 : 1 répétition (le plan en prévoit 3)
export C=~/campagne_$(date +%Y%m%d)
mkdir -p $C
sudo -v
while true; do sudo -n -v; sleep 60; done &   # garde sudo actif pendant les longues boucles
nproc; free -h          # notez vCPU et mémoire pour le tableau 4.1
```
Gardez ce terminal pour toute la séance : les variables y sont définies.

## A2. Ansible (fig. 11)
```bash
cd $REPO/infrastructure/ansible
ansible-playbook site.yml --ask-become-pass   # 1re fois, pas de capture
ansible-playbook site.yml --ask-become-pass   # 2e fois
```
**C02_ansible_changed0.png** : le bloc `PLAY RECAP` de la 2e exécution, avec `changed=0` et `failed=0`.

## A3. Services Open5GS et Mosquitto
```bash
sudo systemctl status open5gs-amfd open5gs-smfd open5gs-upfd open5gs-nssfd --no-pager | grep -E "●|Active"
docker ps --format '{{.Names}} {{.Status}}' | grep mosquitto
```
**A1_open5gs_services.png** (annexe) : chaque service en `active (running)`. Mosquitto doit être `Up`, sinon relancez `ansible-playbook site.yml`.

## A4. Lancer l'enregistrement Wireshark AVANT le RAN
Dans un **terminal 2**, laissez tourner :
```bash
sudo tcpdump -i lo -w /tmp/ngap.pcap 'sctp or udp port 2152'
```

## A5. gNodeB et UE (fig. 16 et 17 fusionnées)
Terminal 1 :
```bash
cd $REPO
sudo 5g-network/ueransim/ran-start.sh stop
sudo 5g-network/ueransim/ran-start.sh start
sudo 5g-network/ueransim/ran-start.sh status
grep -E "PDU Session establishment is successful|TUN interface" /var/log/reeferguard/ue-miot.log | tail -3
```
**C04_ran_pdu.png** : la sortie de `status` et la ligne `PDU Session establishment is successful`.
Au bout de 20 secondes, arrêtez tcpdump (Ctrl+C dans le terminal 2).

## A6. Interfaces (fig. 15 et 18 fusionnées)
```bash
ip -br addr show ogstun; ip -br addr show ogstun2
sudo ip netns exec ue-embb ip -br addr show uesimtun0
sudo ip netns exec ue-miot ip -br addr show uesimtun0
```
**C05_interfaces.png** : ogstun en 10.45.0.1, ogstun2 en 10.46.0.1, l'UE eMBB en 10.45.x.x, l'UE MIoT en 10.46.x.x.

## A7. Preuve du slicing (nouvelle, CA-05)
```bash
sudo grep -E "S_NSSAI|DNN" /var/log/open5gs/amf.log | tail -4
sudo grep -iE "ipv4" /var/log/open5gs/smf.log | tail -4
```
**C06_slices_amf_smf.png** : `imsi-…001 DNN[internet] S_NSSAI[SST:1]` et `imsi-…002 DNN[miot] S_NSSAI[SST:3]`, puis les adresses. Surlignez les deux lignes de l'AMF.

## A8. Wireshark (nouvelle)
Sur l'hôte (PowerShell) :
```powershell
scp <utilisateur>@192.168.56.10:/tmp/ngap.pcap .
```
Ouvrez le fichier dans Wireshark. Dans Édition > Préférences > Protocols > NAS-5GS, cochez « Try to detect and decode 5G-EA0 ciphered messages ». Filtre : `ngap`.
**C07_wireshark_ngap.png** : Registration request, Authentication, Security mode, Registration accept, PDU session establishment request et accept. Dans le panneau du bas, dépliez le S-NSSAI (SST 3) d'un message de l'UE MIoT.

## A9. Passage par la 5G (fig. 21)
```bash
cd $REPO/applications/video/scripts
./build_receiver.sh        # image du récepteur (nécessaire pour la suite)
./prepare_videos.sh        # vidéos de test (nécessaire pour E2 à E4)
./check_path.sh
```
**C08_check_path.png** : la ligne « OK : … paquets GTP-U vus ».

## A10. Interface web Open5GS (fig. 14)
Dans le terminal 2 :
```bash
cd ~/open5gs-2.8.0/webui
HOSTNAME=0.0.0.0 PORT=9999 npm run dev
```
Sur l'hôte, ouvrez http://192.168.56.10:9999.
**C03_webui_abonnes.png** : la liste avec les deux IMSI et le détail de l'abonné MIoT (SST 3, DNN `miot`). Ensuite, Ctrl+C.

## A11. Kubernetes (nouvelle)
Terminal 1 :
```bash
minikube start
cd $REPO
export REEFERGUARD_DB_PASSWORD="$DBPW"
ansible-playbook -i infrastructure/ansible/inventory.ini infrastructure/ansible/iot-db.yml --ask-become-pass
bash applications/iot/deploy-api.sh
bash monitoring/deploy-monitoring.sh
kubectl get pods,svc -n reeferguard
```
**C09_kubectl_pods.png** : les pods iot-api, prometheus et grafana en `Running`, et les services backend-iot, prometheus et grafana.

## A12. Backend MIoT (terminal 3, à laisser tourner toute la séance)
```bash
source ~/venv-iot/bin/activate
cd ~/5G-REEFERGUARD/applications/iot
python3 subscriber.py --mqtt-host 172.30.0.10 --mqtt-password '<mot de passe MQTT>' --db-password '<mot de passe PostgreSQL>'
```

## A13. Redirections de ports (terminaux 4, 5 et 6, à laisser tourner)
```bash
kubectl port-forward --address 0.0.0.0 -n reeferguard svc/backend-iot 8000:8000
kubectl port-forward --address 0.0.0.0 -n reeferguard svc/prometheus 9091:9090   # 9090 est déjà pris par Open5GS sur la VM
kubectl port-forward --address 0.0.0.0 -n reeferguard svc/grafana 3000:3000
```

## A14. Fonctions d'aide (terminal 1, à coller une fois)
```bash
# agents NAMESPACE NB_AGENTS NB_MESSAGES PREFIXE : agents MIoT (1 message/s) à travers la 5G
agents() { sudo ip netns exec "$1" bash -c "source $HOME/venv-iot/bin/activate && cd $REPO/applications/iot && MQTT_HOST=172.30.0.10 ./run_agents.sh $2 1 $3 $4"; }

# taux PREFIXE NB_AGENTS NB_MESSAGES : taux de livraison + délai de livraison, enregistrés dans $C
taux() {
  ( source ~/venv-iot/bin/activate; cd $REPO/applications/iot
    python3 calcul_taux.py --db-password "$DBPW" --prefix "agent-$1" --par-agent "$3" --nb-agents "$2" )
  sudo -u postgres psql -d reeferguard -c "SELECT count(*) AS recus,
     round(avg(extract(epoch FROM received_at-measured_at))*1000) AS delai_moy_ms,
     round((percentile_cont(0.95) WITHIN GROUP (ORDER BY extract(epoch FROM received_at-measured_at))*1000)::numeric) AS delai_p95_ms
     FROM measurements WHERE agent_id LIKE 'agent-$1-%';"
}

# cpu FICHIER : relevé CPU/mémoire en arrière-plan (arrêt : kill $CPU)
cpu() { $REPO/applications/video/scripts/cpu_monitor.sh "$1" & CPU=$!; }
```

## A15. Test rapide et API (fig. 19)
```bash
agents ue-miot 5 30 test
taux test 5 30
```
Résultat attendu : 150 messages sur 150, soit 100 %.
Sur l'hôte, ouvrez http://192.168.56.10:8000/containers, puis `/containers/CONT-test-1/measurements`. Si l'identifiant affiché diffère, utilisez celui de la liste.
**C10_api_mesures.png** : la réponse JSON formatée.
```bash
sudo -u postgres psql -d reeferguard -c "SELECT container_id, sequence, temperature, humidity, reefer_status, door_open, received_at FROM measurements ORDER BY id DESC LIMIT 10;"
```
**A3_postgresql.png** (annexe D).

---

# Partie B : campagne de tests

Avant chaque essai : `cd $REPO/5g-network/qos && sudo ./tc-e4.sh off` (sauf mention contraire). Si un UE se déconnecte, relancez `sudo $REPO/5g-network/ueransim/ran-start.sh start` puis `check_path.sh` avant de reprendre.

## B0. Capacité du lien simulé (§4.1, tableau 4.2), environ 4 min
```bash
cd $REPO/5g-network/qos && sudo ./tc-e4.sh off
cd $REPO/applications/video/scripts
for r in 2M 5M 10M 15M 20M 30M 40M 50M 60M; do ./iperf_udp.sh $r 30 $C/capa_$r.json; done
```

## B1. E0 : enregistrement d'UE (§4.2), environ 15 min
Le script arrête le RAN, crée lui-même les abonnés de test et enregistre CPU et mémoire.
```bash
cd $REPO/experiments/E0
sudo ./run_e0.sh 10 25 50 100 200
sudo $REPO/5g-network/ueransim/ran-start.sh start      # remettre les 2 UE de référence
$REPO/applications/video/scripts/check_path.sh
```
Résultats : `experiments/E0/runs/<date_heure>/`.

## B2. E1 : capacité MIoT (§4.3), environ 20 min
Sans vidéo, sans tc, agents dans l'UE MIoT, 60 messages par agent (60 s).
```bash
cd $REPO/5g-network/qos && sudo ./tc-e4.sh off
for r in $(seq 1 $REP); do for n in 10 25 50 100 200 300; do
  P=e1-n$n-r$r; cpu $C/$P-cpu.csv
  agents ue-miot $n 60 $P
  kill $CPU; sleep 5
  taux $P $n 60 | tee $C/$P.txt
done; done
```
Pour le tableau 4.4 : publiés = n × 60 ; reçus, taux et délai dans `$C/e1-*.txt` ; CPU max dans `$C/e1-*-cpu.csv`.

## B3. E2 : capacité vidéo (§4.4), environ 35 min
Sans MIoT, sans tc. Chaque répétition enchaîne la phase vidéo puis la phase iPerf3.
```bash
cd $REPO/5g-network/qos && sudo ./tc-e4.sh off
cd $REPO/applications/video/scripts
for s in s1 s2 s4 s8; do TAG=e2 ./run_scenario.sh $s 60 $REP; done
./summarize.py ../results/*_e2 | tee $C/e2_resume.md
```

## B4. E3 : coexistence, mode partagé au goulot de 10 Mbit/s (§4.5), environ 25 min
Charge fixe : **50 agents** MIoT et **8 caméras** (19 Mbit/s, au-delà du goulot). Notez ces deux valeurs dans le rapport.
```bash
cd $REPO/5g-network/qos && sudo RATE=10 IOT_RATE=2 ./tc-e4.sh shared
cd $REPO/applications/video/scripts
for r in $(seq 1 $REP); do
  # Phase 1 : MIoT seul
  agents ue-miot 50 130 e3-miot-r$r; sleep 5; taux e3-miot-r$r 50 130 | tee $C/e3-miot-r$r.txt
  # Phase 2 : vidéo seule
  TAG=e3-video ./run_scenario.sh s8 60 1
  # Phase 3 : MIoT et vidéo ensemble
  agents ue-miot 50 130 e3-coex-r$r & A=$!
  TAG=e3-coex ./run_scenario.sh s8 60 1
  wait $A; sleep 5; taux e3-coex-r$r 50 130 | tee $C/e3-coex-r$r.txt
done
./summarize.py ../results/*_e3-video ../results/*_e3-coex | tee $C/e3_resume.md
```
**Pendant la phase 3 de la 1re répétition**, sur l'hôte :
- http://192.168.56.10:9091/targets → **A2_prometheus_targets.png** (annexe) : toutes les cibles `UP`.
- http://192.168.56.10:3000, tableau de bord Infrastructure, « Last 15 minutes » → **C11_grafana_infra.png** (fig. 23) : CPU, mémoire, trafic ogstun et ogstun2.
- Tableau de bord MIoT → **C12_grafana_miot.png** (nouvelle).
- Facultatif : tableau de bord eMBB → **C12b_grafana_embb.png**.

## B5. E4 : apport de la différenciation (§4.6), environ 30 min
Même charge que la phase 3 de E3 (50 agents et 8 caméras), goulot de 10 Mbit/s, 2 Mbit/s garantis au MIoT en C.

| Config | Règle tc | Agents MIoT dans |
|---|---|---|
| A : trafic partagé | shared | ue-embb (même tranche que la vidéo) |
| B : tranches seules | shared | ue-miot |
| C : tranches et priorité | prio | ue-miot |

```bash
cd $REPO/applications/video/scripts
e4() {  # e4 CONFIG MODE_TC NAMESPACE_AGENTS
  ( cd $REPO/5g-network/qos && sudo RATE=10 IOT_RATE=2 ./tc-e4.sh $2 )
  for r in $(seq 1 $REP); do
    agents $3 50 130 e4-$1-r$r & A=$!
    TAG=e4-$1 ./run_scenario.sh s8 60 1
    wait $A; sleep 5; taux e4-$1-r$r 50 130 | tee $C/e4-$1-r$r.txt
  done
  ( cd $REPO/5g-network/qos && sudo ./tc-e4.sh status ) > $C/e4-$1-tc.txt
}
e4 A shared ue-embb
e4 B shared ue-miot
e4 C prio   ue-miot
./summarize.py ../results/*_e4-A ../results/*_e4-B ../results/*_e4-C | tee $C/e4_resume.md
```

### B6. Pertes MIoT avec iPerf3 pour E4 (colonne « Pertes MIoT (iPerf3) ») et captures des fig. 25 et 26
```bash
docker run -d --rm --name srv-embb --network dn-5g --ip 172.30.0.30 --entrypoint iperf3 reeferguard/video-rx:latest -s
docker run -d --rm --name srv-miot --network dn-5g --ip 172.30.0.31 --entrypoint iperf3 reeferguard/video-rx:latest -s
cd $REPO/5g-network/qos
ip4() {  # ip4 CONFIG MODE_TC NAMESPACE_MIOT
  sudo RATE=10 IOT_RATE=2 ./tc-e4.sh $2
  sudo ip netns exec $3 iperf3 -c 172.30.0.31 -u -b 1M -l 200 -t 30 > $C/iperf-$1-miot.txt &
  sleep 1
  sudo ip netns exec ue-embb iperf3 -c 172.30.0.30 -u -b 15M -l 1316 -t 30 > $C/iperf-$1-embb.txt
  sleep 3; echo "== $1"; tail -4 $C/iperf-$1-miot.txt; tail -4 $C/iperf-$1-embb.txt
}
ip4 A shared ue-embb
ip4 B shared ue-miot
ip4 C prio   ue-miot
sudo ./tc-e4.sh status
```
**C14_iperf_shared_prio.png** (fig. 26) : les blocs `== B` et `== C` avec les lignes `receiver` et le pourcentage de pertes. On attend environ 44 % de pertes MIoT en B et 0 % en C.
**C13_tc_classes.png** (fig. 25) : la sortie de `status` en mode prio, avec les compteurs `Sent` et `dropped`. La classe MIoT doit afficher 0 rejet.
Si l'UE MIoT affiche « unable to connect », relancez la commande `ip4` concernée. Ce cas est déjà décrit dans `docs/Kossi.md` §8.3.

---

# Partie C : remise en état et envoi

```bash
cd $REPO/5g-network/qos && sudo ./tc-e4.sh off
docker stop srv-embb srv-miot
sudo $REPO/5g-network/ueransim/ran-start.sh stop
cd ~ && tar czf resultats_$(date +%Y%m%d).tgz $(basename $C) \
   -C $REPO experiments/E0/runs applications/video/results
```
Arrêtez le subscriber et les redirections de ports (Ctrl+C).

Envoyez-moi :
1. le dossier `captures/` ;
2. l'archive `resultats_<date>.tgz` (à récupérer avec `scp`).

Avec ces fichiers, je remplis les tableaux 4.1 à 4.7, je trace les figures 28 à 34 et j'insère les captures avec leurs légendes.

## Récapitulatif des captures (18, plus 2 facultatives)
| Fichier | Figure | Section |
|---|---|---|
| C01_terraform_plan | nouvelle | 3.1 |
| C02_ansible_changed0 | 11 | 3.1 |
| C03_webui_abonnes | 14 | 3.2 |
| C04_ran_pdu | 16 + 17 | 3.3 |
| C05_interfaces | 15 + 18 | 3.3 |
| C06_slices_amf_smf | nouvelle | 3.2 |
| C07_wireshark_ngap | nouvelle | 3.3 |
| C08_check_path | 21 | 3.5 |
| C09_kubectl_pods | nouvelle | 3.6 |
| C10_api_mesures | 19 | 3.4 |
| C11_grafana_infra | 23 | 3.6 |
| C12_grafana_miot (+ C12b eMBB) | nouvelle | 3.6 |
| C13_tc_classes | 25 | 3.7 |
| C14_iperf_shared_prio | 26 | 3.7 |
| C15_vbox_vtx (+ C15b) | 27 | 3.8 |
| A1_open5gs_services | 13 | annexe |
| A2_prometheus_targets | 24 | annexe |
| A3_postgresql | 20 | annexe D |
