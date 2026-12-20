# Correspondance des critères d’acceptation CA-01 à CA-11

Même tableau que l’annexe D du rapport, avec les preuves dans le dépôt.

| Critère | Partie | Preuve dans le dépôt | Section du rapport | Statut |
|---|---|---|---|---|
| CA-01 L’environnement virtuel est provisionné avec Terraform | 1 | `infrastructure/terraform/main.tf`, `create_vm.sh` ; `terraform plan` sans modification | 3.1 | Atteint |
| CA-02 La configuration est automatisée avec Ansible | 1, 2, 3 | `infrastructure/ansible/` (`site.yml`, `open5gs.yml`, `ran.yml`, `iot-db.yml`, rôles) ; `experiments/logs/ansible/ansible.log` (seconde exécution avec `changed=0`) | 3.1 | Atteint |
| CA-03 Le cœur 5G SA démarre et ses fonctions essentielles fonctionnent | 2 | `5g-network/open5gs/config/`, `docs/mireille.md` | 3.2 | Atteint |
| CA-04 Au moins un gNodeB et un UE réalisent les procédures de connexion | 3 | `5g-network/ueransim/`, `experiments/validation/ran_*.txt` | 3.3 | Atteint |
| CA-05 Les profils de tranche sont configurés et vérifiés | 2, 3 | `amf.yaml`, `nssf.yaml`, `smf.yaml`, `upf.yaml` (SST 1 et SST 3) ; `experiments/validation/EXPERIENCE-01-chemin-5G.md` | 3.2, 3.3 | Atteint |
| CA-06 Les agents IoT publient des mesures reçues et enregistrées | 4 | `applications/iot/` ; `experiments/results/resultats_E1.csv` (100 % jusqu’à 300 agents) | 3.4, 4.3 | Atteint |
| CA-07 Des flux vidéo traversent le banc et leur débit est mesuré | 5 | `applications/video/` ; `experiments/results/resultats_E2.csv` (1 à 8 caméras) | 3.5, 4.4 | Atteint |
| CA-08 Les essais E1 à E4 sont exécutés | 6 | `experiments/results/` et `experiments/campagne_20261219/` | 4.3 à 4.6 | Atteint, avec réserve : une répétition par essai |
| CA-09 Les résultats distinguent les UE simulés des agents applicatifs | 3, 4 | `experiments/E0/resultats_E0.csv` (UE) et `resultats_E1.csv` (agents derrière un UE) | 4.2, 4.3 | Atteint |
| CA-10 Les limites de l’émulation et la portée des résultats sont présentées | 6 | `experiments/results/analyse_resultats.md` (§8), `README.md` (§9) | 4.8 | Atteint |
| CA-11 Code, configurations et documentation sont versionnés sur GitHub | Toutes | ce dépôt (branche `main`) | Annexe E | Atteint |
