# Partie 4 : MIoT, surveillance des conteneurs frigorifiques

Ce dossier contient les agents IoT simulés, la configuration MQTT et le backend de supervision.

> Statut : document de conception. Les valeurs marquées **(à valider)** doivent être confirmées avec l'équipe, puis le membre 6 doit être informé.

## 1. Format des messages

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

## 2. Convention MQTT

- **Topic :** `reeferguard/containers/{container_id}/telemetry`
  Exemple : `reeferguard/containers/CONT-001/telemetry`
- **QoS :** niveau 1 (au moins une fois). Les doublons sont gérés grâce à `message_id`.
  Raison : éviter les pertes de mesures tout en acceptant des doublons, qui sont filtrés par le backend.
- **Broker :** Mosquitto, écoute sur toutes les interfaces, identifiants fictifs de laboratoire.
- **Emplacement du broker et de PostgreSQL :** VM ou Minikube, à valider avec le membre 6 (partie 6).

Toute modification de ce format ou du topic doit être communiquée au membre 6.

## 3. Seuils d'alerte

| Paramètre | Valeur proposée | Statut |
|---|---|---|
| Température maximale | -15 °C | (à valider) |
| Humidité maximale | 90 % | (à valider) |
| Délai « terminal silencieux » | 60 secondes | (à valider) |

Les seuils sont des paramètres de configuration, pour pouvoir les modifier sans changer le code.

## 4. Règles d'alerte

- Température supérieure au seuil : alerte « température élevée ».
- Humidité supérieure au seuil : alerte « humidité élevée ».
- Porte ouverte : information enregistrée.
- Aucun message reçu depuis le délai configuré : alerte « terminal silencieux ».

## 5. Tests prévus

- Réception des messages par le broker.
- Cohérence des données dans PostgreSQL.
- Messages reçus par seconde.
- Taux de livraison, calculé à partir de `sequence`, en tenant compte des doublons et des délais d'attente.
- Essais avec 10, 25, 50 et 100 agents.

Les résultats seront placés dans `experiments/results/` et `experiments/reports/`.
