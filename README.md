# 5G-REEFERGUARD

Réseau 5G privé Standalone (SA), entièrement virtualisé, pour la supervision d'un terminal portuaire frigorifique.

## 1. Présentation

**5G-REEFERGUARD** déploie et évalue un réseau 5G privé inspiré des besoins d'un terminal portuaire
frigorifique. Le projet étudie la coexistence de deux familles de services sur la même infrastructure :

| Service | Tranche 5G | Usage |
|---|---|---|
| **MIoT** | SST 3, DNN `miot` | Supervision des conteneurs frigorifiques par des capteurs simulés (MQTT) |
| **eMBB** | SST 1, DNN `internet` | Vidéosurveillance des zones de stockage, de manutention et de circulation |

## 2. Objectifs

- Déployer un cœur 5G SA avec Open5GS.
- Simuler le réseau d'accès et les terminaux avec UERANSIM.
- Développer une application de supervision IoT (MQTT, FastAPI, PostgreSQL).
- Transmettre des flux vidéo de surveillance (FFmpeg).
- Orchestrer les applications avec Kubernetes (Minikube).
- Superviser les services et évaluer leur qualité de service (Prometheus, Grafana, iPerf3, `tc`).

## 3. Architecture

```text
 VM Ubuntu 24.04 (VirtualBox)

  espace de noms ue-embb             espace de noms ue-miot
  caméras (FFmpeg)                   capteurs (agents MQTT)
  UE SST 1 ── uesimtun0              UE SST 3 ── uesimtun0
        └────────── pont br-ran ──────────┘        lien radio simulé
                        │
                 gNodeB (UERANSIM)
                        │  NGAP / GTP-U
                 Cœur 5G Open5GS (AMF, SMF, UPF, NSSF…)
                 ├── ogstun   10.45.0.0/16 (eMBB)
                 └── ogstun2  10.46.0.0/16 (MIoT)
                        │
                 réseau de données Docker dn-5g (172.30.0.0/24)
                 récepteur vidéo, courtier MQTT
```

| Réseau | Plage | Rôle |
|---|---|---|
| Accès radio simulé | `10.200.0.0/24` | Lien gNodeB – UE (`br-ran`) |
| Tranche eMBB | `10.45.0.0/16` | Trafic vidéo |
| Tranche MIoT | `10.46.0.0/16` | Trafic des capteurs |
| Réseau de données | `172.30.0.0/24` | Services applicatifs (`dn-5g`) |

Détails : [`docs/adressage-routage.md`](docs/adressage-routage.md).

## 4. Technologies

| Composant | Technologies |
|---|---|
| Infrastructure | VirtualBox, Terraform, Ansible |
| Conteneurisation | Docker |
| Orchestration | Kubernetes, Minikube |
| Cœur 5G | Open5GS 2.8.0 |
| Réseau d'accès simulé | UERANSIM v3.2.7 |
| Communication IoT | Mosquitto (MQTT) |
| Backend | Python, FastAPI |
| Base de données | PostgreSQL |
| Vidéo | FFmpeg |
| Supervision | Prometheus, Grafana |
| Tests réseau | iPerf3, Linux Traffic Control (`tc`) |
| Versionnement | Git, GitHub |

## 5. Démarrage rapide

> **Prérequis** : sur un hôte Windows, VirtualBox doit utiliser **VT-x**. Hyper-V et la sécurité basée sur
> la virtualisation (VBS) doivent être désactivés. Sinon, la VM se fige sous charge et les mesures ne sont
> pas valables. Voir [`docs/Kossi.md`](docs/Kossi.md), §9.

```bash
# 1. Socle, cœur 5G, réseau de données et RAN (depuis infrastructure/ansible, pour que ansible.cfg soit lu)
cd infrastructure/ansible
ansible-playbook site.yml    --ask-become-pass
ansible-playbook open5gs.yml --ask-become-pass
ansible-playbook ran.yml     --ask-become-pass
cd ../..

# 2. Abonnés de test : à créer dans la WebUI Open5GS (voir docs/mireille.md, §6)

# 3. gNodeB et UE
sudo 5g-network/ueransim/ran-start.sh start

# 4. Vérifier que le trafic d'un UE traverse bien la 5G
applications/video/scripts/check_path.sh        # attendu : « OK : ... paquets GTP-U vus »
```

## 6. État d'avancement (14/12/2026)

| Partie | Domaine | État |
|---|---|---|
| 1 | Infrastructure (Terraform, Ansible) | ✅ Terminée. Journaux Ansible versionnés, playbooks idempotents |
| 2 | Cœur 5G Open5GS | ✅ Opérationnel. Rôle Ansible à compléter (`ogstun2`, routage IPv4, abonnés) |
| 3 | RAN UERANSIM | ✅ Terminée. Mesures de la campagne prévues en semaine 4 |
| 4 | MIoT (agents, MQTT, API) | 🟡 Code fonctionnel en local. Configuration du courtier et de PostgreSQL, essai via la 5G à faire |
| 5 | eMBB (vidéo) | 🟡 Scripts prêts, scénario `s1` validé à travers la 5G. Campagne à faire |
| 6 | Intégration et QoS | 🟡 Supervision de l'infrastructure en place. Applications sur Kubernetes et essais E1 à E4 à faire |

## 7. Scénarios expérimentaux

| Essai | Description | État |
|---|---|---|
| E0 | Enregistrement massif d'UE | ✅ 198 UE sur 200 enregistrés |
| E1 | Trafic IoT seul (10 à 100 agents) | ⏳ |
| E2 | Trafic vidéo seul (1, 2, 4 et 8 flux) | ⏳ |
| E3 | Coexistence IoT et vidéo | ⏳ |
| E4 | Coexistence avec différenciation des services (tranches et `tc`) | ⏳ Règles `tc` validées sur la chaîne 5G |

Les résultats sont rangés dans [`experiments/`](experiments/).

## 8. Organisation du dépôt

```text
5G-REEFERGUARD/
├── 5g-network/          # Configurations Open5GS, UERANSIM, règles tc (qos/)
├── applications/        # Application MIoT (iot/) et vidéo (video/)
├── docs/                # Comptes rendus des parties, adressage, Open5GS
├── experiments/         # Essais (E0, validations) et résultats
├── infrastructure/      # Terraform (VM) et Ansible (rôles et playbooks)
├── kubernetes/          # Manifests de déploiement
├── monitoring/          # Prometheus et Grafana
├── repartition_des_taches/
├── CONTRIBUTING.md
└── README.md
```

## 9. Documentation

| Document | Contenu |
|---|---|
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | Règles de travail avec Git et GitHub |
| [`infrastructure/GUIDE_INFRASTRUCTURE.md`](infrastructure/GUIDE_INFRASTRUCTURE.md) | Création et configuration de la VM |
| [`docs/mireille.md`](docs/mireille.md) | Partie 2 : cœur 5G Open5GS |
| [`docs/Kossi.md`](docs/Kossi.md) | Partie 3 : réseau d'accès simulé, E0, règles `tc` |
| [`docs/hamza.md`](docs/hamza.md) | Partie 5 : transmission vidéo eMBB |
| [`docs/adressage-routage.md`](docs/adressage-routage.md) | Plan d'adressage et chemin du trafic |
| [`applications/iot/README.md`](applications/iot/README.md) | Partie 4 : agents MQTT, backend et API |
| [`repartition_des_taches/`](repartition_des_taches/) | Objectifs, livrables et critères de chaque partie |

## 10. Portée des résultats

Le projet est réalisé dans un laboratoire virtualisé. UERANSIM ne simule ni la propagation radio ni le
partage des ressources radio : les résultats décrivent le comportement de la pile logicielle sur la VM, et
non celui d'un réseau 5G physique. Les tranches (S-NSSAI) ne réservent aucune ressource. La différenciation
mesurée dans l'essai E4 repose sur les règles Linux `tc`, documentées séparément du slicing 3GPP.

## 11. Collaboration

Avant de contribuer, chaque membre lit [`CONTRIBUTING.md`](CONTRIBUTING.md) et en respecte les règles communes.
