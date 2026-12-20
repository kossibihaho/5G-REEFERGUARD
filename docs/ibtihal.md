# Partie 6 — Infrastructure, intégration, supervision et QoS

**Responsable : Ibtihal El Abbassi**

## 1. Objectifs

Cette partie a pour objectif de mettre en place l'infrastructure du projet 5G-REEFERGUARD, d'intégrer les différentes contributions de l'équipe, d'automatiser les déploiements, de superviser les services et d'évaluer les performances de l'architecture globale.

## 2. Environnement technique

| Composant | Technologie |
|---|---|
| Virtualisation | VirtualBox |
| Système d'exploitation | Ubuntu Server 24.04 |
| Ressources VM | 4 vCPU, 8 Go RAM, 80 Go disque |
| Infrastructure as Code | Terraform |
| Gestion de configuration | Ansible |
| Conteneurisation | Docker |
| Orchestration | Kubernetes / Minikube |
| Supervision | Prometheus, Grafana, Node Exporter |
| Gestion du code | Git et GitHub |

## 3. Infrastructure et automatisation

L'environnement d'intégration repose sur une machine virtuelle provisionnée avec Terraform et configurée avec Ansible.

Les outils et dépendances nécessaires au fonctionnement des différents composants sont installés à travers les playbooks Ansible.

Cette approche facilite la reproductibilité de l'environnement et réduit les configurations manuelles.

## 4. Architecture d'intégration

L'architecture combine plusieurs modes de déploiement.

| Composant | Mode de déploiement |
|---|---|
| Open5GS | Services natifs Ubuntu |
| UERANSIM | Processus natifs et namespaces réseau |
| MongoDB | Docker |
| Mosquitto | Docker, réseau dn-5g |
| PostgreSQL | Service natif Ubuntu |
| Subscriber MQTT | Processus Python |
| FastAPI | Kubernetes |
| Récepteur vidéo | Docker, réseau dn-5g |
| Prometheus | Kubernetes |
| Grafana | Kubernetes |
| Node Exporter | Service natif Ubuntu |

Les deux UE simulés permettent de séparer les trafics MIoT et eMBB.

- MIoT : réseau 10.46.0.0, broker MQTT à l'adresse 172.30.0.10.
- eMBB : réseau 10.45.0.0, récepteur vidéo à l'adresse 172.30.0.20.

Les agents IoT et les émetteurs vidéo utilisent leurs namespaces respectifs pour transmettre les données à travers le réseau 5G simulé.

## 5. Déploiement Kubernetes

Les services FastAPI, Prometheus et Grafana sont déployés dans le namespace `reeferguard`.

La conteneurisation de FastAPI permet son déploiement à travers un Deployment Kubernetes et son exposition interne via le Service ClusterIP `backend-iot`.

Les identifiants PostgreSQL sont transmis à FastAPI à travers un Secret Kubernetes, sans les intégrer aux manifests publiés.

### Fichiers principaux

- `applications/iot/Dockerfile.api`
- `applications/iot/deploy-api.sh`
- `infrastructure/ansible/iot-db.yml`
- `kubernetes/deployments/iot-api.yaml`
- `kubernetes/services/iot-api-service.yaml`

Le playbook `iot-db.yml` configure PostgreSQL, crée les ressources manquantes et autorise les connexions depuis le réseau Minikube.

Son idempotence a été vérifiée sur la VM d'intégration.

## 6. Supervision

Prometheus collecte les métriques des différents composants.

| Target | Endpoint |
|---|---|
| Prometheus | localhost:9090 |
| Node Exporter | host.minikube.internal:9100 |
| FastAPI MIoT | backend-iot:8000 |
| Récepteur vidéo | host.minikube.internal:8080 |

Trois dashboards Grafana ont été configurés.

### Infrastructure Monitoring

- Utilisation CPU.
- Utilisation de la mémoire RAM.
- Espace disque.
- Activité réseau.

### MIoT Monitoring

- Nombre d'agents actifs.
- Nombre estimé de messages envoyés.
- Nombre de messages reçus.
- Taux de livraison estimé.
- Messages reçus par seconde.
- Alertes par type.

### eMBB Monitoring

- Débit vidéo par caméra.
- Datagrammes UDP reçus.
- Pertes MPEG-TS estimées.
- Interruptions vidéo.
- Volume de données reçu.
- Durée des interruptions.

Les dashboards sont provisionnés automatiquement à partir des fichiers JSON présents dans `monitoring/grafana/dashboards/`.

## 7. Déploiement et vérification

Après installation de l'infrastructure, configuration du réseau 5G, provisionnement des abonnés et démarrage de Minikube, les scripts suivants permettent de déployer les composants concernés.

### Configuration PostgreSQL

```bash
ansible-playbook -i infrastructure/ansible/inventory.ini infrastructure/ansible/iot-db.yml --ask-become-pass
```

Sur une nouvelle installation, la variable `REEFERGUARD_DB_PASSWORD` doit être renseignée avant la création de l'utilisateur PostgreSQL.

### Déploiement FastAPI

```bash
bash applications/iot/deploy-api.sh
```

### Déploiement du monitoring

```bash
bash monitoring/deploy-monitoring.sh
```

### Vérification Kubernetes

```bash
kubectl get pods,svc -n reeferguard
```

### Accès à Prometheus

```bash
kubectl port-forward --address 0.0.0.0 -n reeferguard svc/prometheus 9091:9090   # 9090 est déjà pris par Open5GS sur la VM
```

### Accès à Grafana

```bash
kubectl port-forward --address 0.0.0.0 -n reeferguard svc/grafana 3000:3000
```

Ces commandes sont destinées à l'environnement de laboratoire. Le broker MQTT, le subscriber et le récepteur vidéo doivent également être démarrés pour assurer le fonctionnement complet des applications.

## 8. Campagne expérimentale

Campagne finale du 19/12/2026, une répétition par essai (procédure : `experiments/GUIDE_CAMPAGNE.md`, données brutes : `experiments/campagne_20261219/`).

| Expérience | Objectif | Résultat principal |
|---|---|---|
| B0 | Capacité du lien simulé | 60 Mbit/s sans perte notable, limite : le processeur |
| E0 | Enregistrement massif des UE | 198 UE sur 200, sans rejet |
| E1 | Montée en charge MIoT | 300 agents, 100 % de livraison, délai moyen de 6 à 18 ms |
| E2 | Montée en charge eMBB | 8 caméras, 19,99 Mbit/s reçus, 0 % de perte iPerf3 |
| E3 | Coexistence MIoT et eMBB | 50 agents et 8 caméras au goulot de 10 Mbit/s : 100 % de livraison, délai moyen de 5,8 s |
| E4 | Différenciation QoS | Délai MIoT : 8,5 s (A), 5,9 s (B), 5 ms (C) ; débit vidéo inchangé |

Les résultats détaillés sont disponibles dans :

- `experiments/results/resultats_B0_capacite.csv`
- `experiments/E0/resultats_E0.csv`
- `experiments/results/resultats_E1.csv`
- `experiments/results/resultats_E2.csv`
- `experiments/results/resultats_E3.csv`
- `experiments/results/resultats_E4.csv`
- `experiments/results/analyse_resultats.md`

## 9. Différenciation QoS

Les règles Linux tc de la partie 3 (`5g-network/qos/tc-e4.sh`) créent un goulot de 10 Mbit/s et comparent trois configurations :

- A, trafic partagé : file commune, agents MIoT dans l’UE eMBB.
- B, tranches seules : file commune, agents MIoT dans l’UE MIoT.
- C, tranches et priorité : agents dans l’UE MIoT, 2 Mbit/s garantis et priorité à la classe MIoT.

La livraison MQTT reste de 100 % partout (TCP et QoS 1 retransmettent). La différence porte sur le délai : 8,5 s en A, 5,9 s en B et 5 ms en C, et iPerf3 mesure 26 %, 38 % puis 0 % de pertes MIoT. En C, la classe MIoT ne rejette aucun paquet et la vidéo garde le même débit (environ 9,3 Mbit/s). Les tranches seules ne suffisent pas : il faut la priorité tc en plus.

## 10. Difficultés rencontrées et solutions

| Difficulté | Solution |
|---|---|
| Interruption des port-forwards | Relance des port-forwards |
| Perte de connectivité des UE | Réinitialisation des sessions UERANSIM |
| Erreurs d'authentification MQTT | Vérification des identifiants |
| Connexion Kubernetes vers PostgreSQL | Configuration réseau et authentification PostgreSQL |
| Dépendance Python manquante | Installation de prometheus-client |
| Conflit avec le récepteur vidéo permanent | Utilisation de conteneurs expérimentaux temporaires |

## 11. Limites et perspectives

- Une seule répétition valide par scénario sur la VM d'intégration.
- Reproductibilité du déploiement sur une VM vierge à confirmer.
- Absence d'interface radio 5G réelle.
- Différenciation QoS réalisée par Linux tc.
- Délais de livraison MQTT et retransmissions à approfondir.
- Instabilités ponctuelles des sessions 5G simulées.

## 12. Conclusion

La partie 6 a permis d'intégrer les différents composants du projet 5G-REEFERGUARD dans un environnement commun, automatisé et supervisé.

Les essais réalisés démontrent la faisabilité de la transmission simultanée des trafics MIoT et eMBB, du déploiement applicatif Kubernetes et de la différenciation QoS dans un environnement 5G simulé.
