# Procédure de démonstration finale

Durée : 20 minutes environ. La VM est déjà installée (Terraform et Ansible, voir `README.md`, §5) et VirtualBox utilise VT-x. Les commandes détaillées et les captures sont dans [`experiments/GUIDE_CAMPAGNE.md`](../experiments/GUIDE_CAMPAGNE.md), partie A.

## 1. Préparation (avant la séance)

```bash
cd ~/5G-REEFERGUARD && git pull
export REPO=~/5G-REEFERGUARD
minikube start
bash applications/iot/deploy-api.sh
bash monitoring/deploy-monitoring.sh
```
Dans des terminaux séparés, laisser tourner le backend MIoT (`subscriber.py`) et les redirections de ports : API sur 8000, Prometheus sur 9091 (`svc/prometheus 9091:9090`, car 9090 est pris par Open5GS) et Grafana sur 3000.

## 2. Déroulé

| Étape | Commande ou action | Ce que l’on montre |
|---|---|---|
| 1. Cœur 5G | `sudo systemctl status open5gs-amfd open5gs-smfd open5gs-upfd --no-pager` | Fonctions du cœur actives (CA-03) |
| 2. RAN et sessions | `sudo 5g-network/ueransim/ran-start.sh start` puis `status` | gNodeB connecté, deux UE avec leur session PDU (CA-04) |
| 3. Tranches | `ip -br addr show ogstun`, `ip -br addr show ogstun2`, puis `uesimtun0` dans chaque namespace | eMBB en 10.45.0.0/16, MIoT en 10.46.0.0/16 (CA-05) |
| 4. Passage par la 5G | `applications/video/scripts/check_path.sh` | « OK : … paquets GTP-U vus » |
| 5. MIoT | `sudo ip netns exec ue-miot bash -c "source ~/venv-iot/bin/activate && cd $REPO/applications/iot && MQTT_HOST=172.30.0.10 ./run_agents.sh 5 1 30 demo"`, puis ouvrir `http://192.168.56.10:8000/containers` | Mesures reçues, enregistrées et consultables (CA-06) |
| 6. Supervision | Grafana (`http://192.168.56.10:3000`) : tableaux Infrastructure, MIoT, eMBB | Charge de la VM et trafic par tranche |
| 7. Différenciation | `cd 5g-network/qos` puis `sudo RATE=10 IOT_RATE=2 ./tc-e4.sh shared`, puis `prio`, avec la vidéo `s8` et les agents en parallèle ; `./tc-e4.sh status` | En `prio`, la classe MIoT ne rejette aucun paquet et le délai reste de quelques millisecondes |
| 8. Résultats | `experiments/results/analyse_resultats.md` | Synthèse B0 et E0 à E4 |

## 3. Fin de séance

```bash
cd $REPO/5g-network/qos && sudo ./tc-e4.sh off
sudo $REPO/5g-network/ueransim/ran-start.sh stop
```
