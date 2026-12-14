# Planning et responsables — 5G-REEFERGUARD

Source : cahier des charges, §12.1 (planning sur cinq semaines) et §12.2 (pôles).
Dates calculées à partir du premier commit du dépôt (lundi 30/11/2026) : **à confirmer par l'équipe**.

## 1. Responsables

Noms déduits des auteurs des commits : **à confirmer par chaque membre**.

| Partie | Domaine | Responsable | Compte GitHub | Branche |
|---|---|---|---|---|
| 1 | Infrastructure initiale (Terraform, Ansible) | Kossi | kossibihaho | — (déjà réalisée) |
| 2 | Cœur 5G Open5GS, slices, abonnés | Mireille | à compléter | `feature/partie2-open5gs-core` |
| 3 | RAN UERANSIM, adressage, E0, règles tc | Kossi | kossibihaho | `feature/ueransim` |
| 4 | MIoT : agents, MQTT, PostgreSQL, alertes, API | Abdellatif | AbdellatifAitSiAhmed | `feature/miot` |
| 5 | eMBB : flux vidéo, récepteur, iPerf3 | Hamza | hamzaaskme-sys | `feature/embb-video` |
| 6 | Intégration, Kubernetes, supervision, QoS | Ibtihal | IBTIHALELLE | `feature/integration` |

## 2. Planning sur cinq semaines

| Semaine | Dates | Travaux | Jalon | Parties |
|---|---|---|---|---|
| S1 | 30/11 – 06/12 | VM avec Terraform, configuration Ansible, Docker et Minikube, dépôt GitHub, déploiement initial d'Open5GS et UERANSIM | Environnement opérationnel et connexion 5G SA de laboratoire | 1, 2, 3 |
| S2 | 07/12 – 13/12 | Profils de service et slices, broker MQTT, premier agent de conteneur | Première télémétrie reçue de bout en bout | 2, 3, 4 |
| S3 | 14/12 – 20/12 | Population IoT, flux vidéo FFmpeg, backend, stockage, premiers tableaux de bord | Deux cas d'usage intégrés | 4, 5, 6 |
| S4 | 21/12 – 27/12 | Campagne E1 à E4, règles Linux tc, répétitions, collecte des résultats | Jeu de mesures reproductible | 3, 6 (avec 4 et 5) |
| S5 | 28/12 – 03/01 | Analyse, graphiques et limites, Kubernetes, rapport et démonstration | Livrables finaux et dépôt documenté | 6 (tous) |

## 3. État au 14/12/2026 (audit du dépôt)

| Jalon | État |
|---|---|
| S1 : environnement et connexion 5G SA | Atteint sur la VM ; configurations Open5GS poussées le 14/12, pas encore fusionnées dans `main` |
| S2 : première télémétrie de bout en bout | Chemin MQTT prouvé depuis un UE (`experiments/validation/`) ; emplacement définitif du broker à décider (parties 2, 4, 6) |
| S3 : deux cas d'usage intégrés | Coexistence MIoT et vidéo validée en local, pas encore à travers la 5G |
| S4 : campagne E1 à E4 | Non commencée ; E0 réalisé (partie 3) |
| S5 : livrables finaux | Non commencée |

Toute modification de ce planning est communiquée à la partie 6.
