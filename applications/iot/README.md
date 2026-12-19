# Partie 4 : MIoT, surveillance des conteneurs frigorifiques

Ce dossier contient les agents IoT simulés, le backend de supervision et l'API de consultation.

> Statut : implémentation terminée, testée en local puis à travers la 5G (essais E1, E3 et E4, `experiments/results/`). API déployée dans Minikube (section 9). Les seuils marqués **(à valider)** doivent être confirmés avec l'équipe ; le membre 6 doit être informé des choix de format, de topic et de QoS.

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `agent.py` | Agent simulé : envoie des mesures d'un conteneur via MQTT. |
| `run_agents.sh` | Lance plusieurs agents en parallèle pour les tests de charge. |
| `subscriber.py` | Backend : reçoit les mesures, les enregistre, génère les alertes et détecte les terminaux silencieux. |
| `api.py` | API FastAPI de consultation (conteneurs, mesures, alertes). |
| `schema.sql` | Schéma PostgreSQL (tables `measurements` et `alerts`). |
| `calcul_taux.py` | Calcul du taux de livraison à partir de la base. |
| `Dockerfile.api`, `deploy-api.sh` | Image de l’API et déploiement dans Minikube (section 9). |
| `requirements.txt` | Dépendances Python (`paho-mqtt`, `psycopg2-binary`, `fastapi`, `uvicorn`, `prometheus-client`). |

Le mot de passe MQTT et le mot de passe PostgreSQL sont des **identifiants de laboratoire**. Ils ne sont jamais publiés dans le dépôt : ils sont passés en paramètre à l'exécution.

## 2. Format des messages

Chaque agent envoie un message JSON par mesure :

```json
{
  "message_id": "agent-001-000042",
  "container_id": "CONT-001",
  "agent_id": "agent-001",
  "sequence": 42,
  "timestamp": "2026-12-09T10:15:00Z",
  "temperature": -18.5,
  "humidity": 85.2,
  "reefer_status": "on",
  "door_open": false
}
```

| Champ | Type | Description |
|---|---|---|
| `message_id` | texte | Identifiant unique du message (détection des doublons). |
| `container_id` | texte | Conteneur mesuré. |
| `agent_id` | texte | Agent simulé qui envoie le message. |
| `sequence` | entier | Numéro croissant par agent (calcul du taux de livraison). |
| `timestamp` | date ISO 8601 (UTC) | Date et heure de la mesure. |
| `temperature` | nombre | Température en °C. |
| `humidity` | nombre | Humidité en %. |
| `reefer_status` | texte | `on` ou `off` (état de l'unité de réfrigération). |
| `door_open` | booléen | `true` si la porte est ouverte. |

Les mesures sont **simulées** : elles sont tirées au hasard dans des plages réalistes. La plage normale de température (-19 à -17 °C) est centrée sur -18 °C, valeur de référence pour les produits surgelés.

## 3. Convention MQTT

- **Topic :** `reeferguard/containers/{container_id}/telemetry`
  Exemple : `reeferguard/containers/CONT-001/telemetry`
- **QoS :** niveau 1 (au moins une fois). Les doublons sont gérés grâce à `message_id`.
- **Broker :** Mosquitto, écoute sur le port 1883 (toutes interfaces), identifiant obligatoire.
- **Emplacement du broker et de PostgreSQL :** VM (à confirmer avec le membre 6).

## 4. Base de données

Base `reeferguard` sur PostgreSQL 16, deux tables :

- `measurements` : une ligne par message. `message_id` est unique, ce qui évite les doublons.
- `alerts` : une ligne par alerte (`container_id`, `alert_type`, `detail`, `created_at`).

## 5. Règles d'alerte

| Règle | Seuil | Statut |
|---|---|---|
| Température trop haute | > -15 °C | (à valider) |
| Humidité trop haute | > 90 % | (à valider) |
| Terminal silencieux | aucun message depuis 60 s | (à valider) |
| Porte ouverte | enregistrée dans `measurements` (`door_open`), pas d'alerte | — |

Les seuils sont des paramètres (`TEMP_MAX`, `HUM_MAX` dans `subscriber.py`, `--silence-seconds` en ligne de commande).

## 6. Lancer le système

Ordre de démarrage :

```bash
# 1. Broker MQTT et PostgreSQL (installés par Ansible)
sudo systemctl status mosquitto postgresql --no-pager

# 2. Backend (terminal 1)
python3 subscriber.py --mqtt-password 'MOT_DE_PASSE_MQTT' --db-password 'MOT_DE_PASSE_DB'

# 3. API (terminal 2, environnement ~/venv-iot)
~/venv-iot/bin/uvicorn api:app --host 0.0.0.0 --port 8000

# 4. Agents (terminal 3)
python3 agent.py --agent-id agent-001 --container-id CONT-001 --user agents --password 'MOT_DE_PASSE_MQTT' --interval 2 --count 30
```

Pour plusieurs agents : `MQTT_HOST=<adresse du courtier> ./run_agents.sh 25 2 30`.

## 7. Consulter les données (API)

| Route | Résultat |
|---|---|
| `GET /health` | État de l'API. |
| `GET /containers` | Conteneurs connus, nombre de messages et dernier envoi. |
| `GET /containers/{container_id}/measurements?limit=20` | Dernières mesures d'un conteneur. |
| `GET /alerts?limit=50` | Dernières alertes, toutes ou filtrées par `container_id`. |
| `GET /metrics` | Métriques au format Prometheus (voir ci-dessous). |

Documentation interactive : `http://localhost:8000/docs`.

### Métriques Prometheus (`/metrics`)

| Métrique | Description |
|---|---|
| `reeferguard_agents_actifs` | Agents ayant envoyé un message dans les 60 dernières secondes. |
| `reeferguard_messages_recus_total` | Nombre total de messages enregistrés. |
| `reeferguard_messages_envoyes_total` | Somme, par agent, du plus grand numéro de séquence stocké. |
| `reeferguard_messages_par_seconde` | Messages reçus sur les 60 dernières secondes, divisés par 60. |
| `reeferguard_taux_livraison` | Messages reçus / messages envoyés, entre 0 et 1 (× 100 pour un %). |
| `reeferguard_alertes_total{alert_type}` | Nombre d'alertes par type. |

## 8. Tests réalisés

### 8.1 Tests de charge, débit de 20 messages par seconde et par agent

Machine : VM Ubuntu, 6 processeurs. Chaque agent envoie 200 messages (intervalle 0,05 s), chaque test utilise de nouveaux identifiants.

| Agents | Messages envoyés | Messages enregistrés | Taux de livraison | Remarque |
|---|---|---|---|---|
| 50 | 10 000 | 9 938 | 99,4 % | |
| 75 | 15 000 | 15 000 | 100 % | |
| 90 | 18 000 | 3 148 | 17 % | Charge de la VM très élevée (35), résultat non fiable, à refaire |
| 100 (avant correction) | 20 000 | 12 636 | 63 % | Un commit par message, Mosquitto jette des messages |
| 100 (session non persistante) | 20 000 | 12 433 | 62 % | Déconnexion du backend pendant le test |
| **100 (après correction)** | **20 000** | **20 000** | **100 %** | Écriture par lots, session persistante, file Mosquitto agrandie |

Corrections apportées au backend après le test de Joel :
- un message invalide est ignoré (pas de blocage, pas de fausse alerte « terminal silencieux ») ;
- réabonnement à chaque connexion ;
- écriture par lots (un seul `INSERT` par lot) ;
- session persistante (`clean_session=False`) pour que Mosquitto garde les messages pendant une coupure ;
- file de Mosquitto (`max_queued_messages 100000`).
- validation des champs selon les limites de `schema.sql` : un message hors limites est ignoré ;
- si un lot échoue malgré tout, il est réécrit message par message : seul le message fautif est perdu ;
- reconnexion automatique à PostgreSQL : le lot en cours est conservé pendant une coupure de la base.

Le point de saturation n'a pas été atteint à 100 agents après correction : il se situe au-delà sur cette machine. Le résultat à 90 agents est à refaire.

Le taux se calcule avec `calcul_taux.py --par-agent N --nb-agents M` (N : valeur de `--count`, M : nombre d’agents lancés). Sans ces options, le script prend la plus grande séquence reçue comme nombre envoyé et ne voit pas la perte des derniers messages.

### 8.2 Premiers tests (localhost, 30 messages par agent, 1 message toutes les 2 s)

| Agents | Messages envoyés | Messages reçus | Taux de livraison |
|---|---|---|---|
| 10 | 300 | 300 | 100 % |
| 25 | 750 | 750 | 100 % |
| 50 | 1500 | 1500 | 100 % |
| 100 | 3000 | 3000 | 100 % |

Limite : à ce débit, le système n’est pas saturé. Ces premiers tests sont en localhost ; la montée en charge à travers la 5G (`uesimtun0`, partie 3) est l’essai E1 (`experiments/results/resultats_E1.csv`). La latence n’est pas mesurée.

Les scénarios de dépassement ont été vérifiés : mesures en mode `--scenario alerte`, alertes `temperature_haute`, `humidite_haute` et `terminal_silencieux` générées et enregistrées dans `alerts`.

Les résultats et les logs sont à déposer dans `experiments/results/`, avec les paramètres de chaque test.

## 9. Déploiement de l’API dans Minikube

```bash
applications/iot/deploy-api.sh   # construit l’image, la charge dans Minikube et applique le manifest
```

Le script crée le namespace `reeferguard`, construit l’image `reeferguard/iot-api:local` à partir de `Dockerfile.api`,
la charge dans Minikube, demande le mot de passe PostgreSQL s’il n’existe pas encore de secret `iot-db-secret`,
puis applique `kubernetes/deployments/iot-api.yaml`. Le service `backend-iot:8000` expose l’API et `/metrics`,
cible de Prometheus. La base PostgreSQL est configurée par `infrastructure/ansible/iot-db.yml`.
