# 5G-REEFERGUARD

## Présentation

5G-REEFERGUARD est un projet de déploiement et d'évaluation
d'un réseau 5G privé Standalone (SA), entièrement virtualisé,
inspiré des besoins d'un terminal portuaire frigorifique.

Le projet étudie la coexistence de deux services :

- **MIoT** : supervision de conteneurs frigorifiques simulés
  à travers des capteurs connectés.
- **eMBB** : transmission de flux vidéo pour la supervision
  des zones de stockage et de manutention.

## Objectifs

- Déployer un cœur 5G SA avec Open5GS.
- Émuler le réseau d'accès et les terminaux avec UERANSIM.
- Mettre en place des services IoT et vidéo.
- Orchestrer les applications avec Kubernetes et Minikube.
- Étudier la différenciation des services.
- Mesurer et comparer les performances QoS.

## Architecture technique

| Composant | Technologies |
|---|---|
| Infrastructure | VirtualBox, Terraform, Ansible |
| Conteneurisation | Docker |
| Orchestration | Kubernetes, Minikube |
| Cœur 5G | Open5GS |
| Accès 5G simulé | UERANSIM |
| Communication IoT | Mosquitto MQTT |
| Backend | Python, FastAPI |
| Base de données | PostgreSQL |
| Vidéo | FFmpeg |
| Monitoring | Prometheus, Grafana |
| Tests réseau | iPerf3, Linux Traffic Control |
| Versionnement | Git, GitHub |

## Structure du dépôt

- `docs/` : documentation et architecture.
- `infrastructure/` : Terraform et Ansible.
- `5g-network/` : configurations Open5GS et UERANSIM.
- `applications/` : services IoT, backend et vidéo.
- `kubernetes/` : manifestes Kubernetes.
- `monitoring/` : configurations Prometheus et Grafana.
- `experiments/` : scripts, résultats et rapports de tests.

## Scénarios expérimentaux

| Scénario | Description |
|---|---|
| E1 | Trafic IoT uniquement |
| E2 | Trafic vidéo uniquement |
| E3 | Coexistence IoT et vidéo sans différenciation |
| E4 | Coexistence avec différenciation des services |

## Environnement

Le projet est réalisé dans un laboratoire virtualisé.
Les résultats obtenus représentent les limites et les performances
de cet environnement de simulation ; ils ne constituent pas
une mesure d'un réseau 5G physique.

## Collaboration

Consulter [CONTRIBUTING.md](CONTRIBUTING.md) avant toute contribution.
