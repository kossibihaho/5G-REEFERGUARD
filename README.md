# 5G-REEFERGUARD

## 1. Présentation du projet

**5G-REEFERGUARD** est un projet de déploiement et d'évaluation d'un réseau 5G privé Standalone (SA), entièrement virtualisé, inspiré des besoins d'un terminal portuaire frigorifique.

Le projet porte sur la coexistence de deux types de services :

- **MIoT** : supervision de conteneurs frigorifiques simulés à travers des capteurs connectés.
- **eMBB** : transmission de flux vidéo pour la surveillance des zones de stockage et de manutention.

## 2. Objectifs

- Déployer un cœur 5G SA avec Open5GS.
- Simuler le réseau d'accès et les terminaux avec UERANSIM.
- Développer une application de supervision IoT.
- Mettre en place la transmission de flux vidéo.
- Utiliser Kubernetes et Minikube pour l'orchestration des applications.
- Superviser les services et évaluer leurs performances QoS.

## 3. Technologies utilisées

| Composant | Technologies |
|---|---|
| Infrastructure | VirtualBox, Terraform, Ansible |
| Conteneurisation | Docker |
| Orchestration | Kubernetes, Minikube |
| Cœur 5G | Open5GS |
| Réseau d'accès simulé | UERANSIM |
| Communication IoT | Mosquitto MQTT |
| Backend | Python, FastAPI |
| Base de données | PostgreSQL |
| Vidéo | FFmpeg |
| Supervision | Prometheus, Grafana |
| Tests réseau | iPerf3, Linux Traffic Control |
| Versionnement | Git, GitHub |

## 4. Organisation du dépôt

```text
5G-REEFERGUARD/
├── 5g-network/       # Open5GS et UERANSIM
├── applications/     # Applications IoT et vidéo
├── docs/             # Documentation du projet
├── experiments/      # Tests et résultats
├── infrastructure/   # Terraform et Ansible
├── kubernetes/       # Fichiers de déploiement
├── monitoring/       # Prometheus et Grafana
├── repartition_des_taches/
├── CONTRIBUTING.md
└── README.md
```

## 5. Scénarios expérimentaux

| Scénario | Description |
|---|---|
| E1 | Trafic IoT uniquement |
| E2 | Trafic vidéo uniquement |
| E3 | Coexistence du trafic IoT et vidéo |
| E4 | Coexistence avec différenciation des services |

Les expériences permettront d'observer l'évolution des performances selon le nombre de terminaux IoT et de flux vidéo.

## 6. Organisation du travail

Les tâches sont réparties entre les membres du groupe.

- Partie 1 : Infrastructure initiale (déjà réalisée).
- Partie 2 : Déploiement du cœur 5G avec Open5GS.
- Partie 3 : Simulation du réseau RAN avec UERANSIM.
- Partie 4 : Application MIoT et supervision des conteneurs.
- Partie 5 : Transmission des flux vidéo eMBB.
- Partie 6 : Intégration, Kubernetes, supervision et évaluation QoS.

Consulter le dossier [`repartition_des_taches/`](repartition_des_taches/) pour les détails de chaque partie.

## 7. Guides du projet

- [Guide de contribution](CONTRIBUTING.md)
- [Guide de l'infrastructure](infrastructure/GUIDE_INFRASTRUCTURE.md)
- [Répartition des tâches](repartition_des_taches/)

## 8. Environnement du projet

Le projet est réalisé dans un laboratoire virtualisé. Les résultats obtenus représentent les performances de cet environnement de simulation et ne constituent pas des mesures effectuées sur un réseau 5G physique.

## 9. Collaboration

Avant de contribuer au projet, chaque membre doit consulter le fichier [CONTRIBUTING.md](CONTRIBUTING.md) et respecter les règles communes de travail avec Git et GitHub.
