# Partie 4 : MIoT, surveillance des conteneurs frigorifiques

Ce dossier contient les agents IoT simulés, le backend de supervision et l'API de consultation.

> Statut : implémentation terminée

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `agent.py` | Agent simulé : envoie des mesures d'un conteneur via MQTT. |
| `run_agents.sh` | Lance plusieurs agents en parallèle pour les tests de charge. |
| `subscriber.py` | Backend : reçoit les mesures, les enregistre, génère les alertes et détecte les terminaux silencieux. |
| `api.py` | API FastAPI de consultation (conteneurs, mesures, alertes). |
| `requirements.txt` | Dépendance Python des agents (`paho-mqtt`). |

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

Pour plusieurs agents : `./run_agents.sh 25 2 30`.

## 7. Consulter les données (API)

| Route | Résultat |
|---|---|
| `GET /health` | État de l'API. |
| `GET /containers` | Conteneurs connus, nombre de messages et dernier envoi. |
| `GET /containers/{container_id}/measurements?limit=20` | Dernières mesures d'un conteneur. |
| `GET /alerts?limit=50` | Dernières alertes, toutes ou filtrées par `container_id`. |

Documentation interactive : `http://localhost:8000/docs`.

## 8. Tests réalisés (localhost, 30 messages par agent, 1 message toutes les 2 s)

| Agents | Messages envoyés | Messages reçus | Taux de livraison |
|---|---|---|---|
| 10 | 300 | 300 | 100 % |
| 25 | 750 | 750 | 100 % |
| 50 | 1500 | 1500 | 100 % |
| 100 | 3000 | 3000 | 100 % |

Limite : à ce débit, le système n'est pas saturé. Ces tests ne prennent pas encore en compte le trafic passant par le réseau 5G (`uesimtun0`, partie 3), ni la latence. Pour trouver le point de saturation, il faudra réduire l'intervalle entre les messages ou augmenter le nombre de messages.

Les scénarios de dépassement ont été vérifiés : mesures en mode `--scenario alerte`, alertes `temperature_haute`, `humidite_haute` et `terminal_silencieux` générées et enregistrées dans `alerts`.

Les résultats et les logs sont à déposer dans `experiments/results/`, avec les paramètres de chaque test.
