# Planning et responsables

Le cahier des charges prévoyait cinq semaines. Le projet s’est déroulé sur trois semaines, du 30 novembre au 20 décembre 2026 : les jalons prévus ont été regroupés.

## Responsables

| Partie | Domaine | Responsable | Compte rendu |
|---|---|---|---|
| 1 | Infrastructure : VM, Terraform, Ansible | BIHAHO Kossi | [`infrastructure/GUIDE_INFRASTRUCTURE.md`](../infrastructure/GUIDE_INFRASTRUCTURE.md) |
| 2 | Cœur 5G Open5GS et tranches réseau | RAKOTOMANGA Manohisoa Mireille | [`docs/mireille.md`](mireille.md) |
| 3 | Réseau d’accès simulé UERANSIM, adressage, règles de trafic | BIHAHO Kossi | [`docs/Kossi.md`](Kossi.md) |
| 4 | Service MIoT : agents, MQTT, base de données, alertes, API | AIT SI AHMED Abdellatif | [`applications/iot/README.md`](../applications/iot/README.md) |
| 5 | Service eMBB : flux vidéo, récepteur, mesures | EL OUSKINI Hamza | [`docs/hamza.md`](hamza.md) |
| 6 | Intégration, Kubernetes, supervision, évaluation | EL ABBASSI Ibtihal | [`docs/ibtihal.md`](ibtihal.md) |

## Déroulement

| Période | Travaux | Jalon |
|---|---|---|
| Semaine 1 (30/11 au 06/12) | Création et organisation du dépôt, VM avec Terraform, configuration avec Ansible, répartition des tâches et règles de contribution, rôle Ansible d’UERANSIM, premier déploiement d’Open5GS | Environnement de laboratoire reproductible et socle commun |
| Semaine 2 (07/12 au 13/12) | Manifests Kubernetes et supervision (Prometheus, Grafana, Node Exporter), service MIoT, service vidéo, RAN en espaces de noms, essai E0, règles `tc`, plan d’adressage | Chaque brique fonctionne séparément |
| Semaine 3 (14/12 au 20/12) | Intégration du cœur 5G et de son rôle Ansible, corrections issues de l’audit, correction de l’hôte de virtualisation (VT-x), validation du chemin 5G et des règles `tc`, campagne finale B0 et E0 à E4 (19/12), analyse, rapport et démonstration | Solution intégrée, mesurée et documentée |
