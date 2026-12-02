# PARTIE 4 : Cas d'usage MIoT : surveillance des conteneurs frigorifiques

## 1. Objectif

Développer le système de surveillance des conteneurs frigorifiques du projet 5G-REEFERGUARD.

Ce cas d'usage repose sur des agents IoT simulés qui transmettent périodiquement des données à une plateforme de supervision via MQTT.

## 2. Travaux à réaliser

### 2.1. Définition des données

Chaque agent doit transmettre les informations suivantes :

- Identifiant du conteneur.
- Température.
- Humidité.
- État de l'unité de réfrigération.
- État de la porte : ouverte ou fermée.
- Horodatage de la mesure.
- Numéro de séquence croissant par agent et identifiant unique de message (nécessaires au calcul du taux de livraison et à la détection des doublons).

Le format des données doit être identique pour tous les agents.

### 2.2. Développement des agents IoT

- Développer des agents simulant les capteurs des conteneurs.
- Générer des mesures cohérentes.
- Transmettre les mesures périodiquement.
- Permettre de modifier le nombre d'agents actifs.
- Identifier chaque agent de manière unique.
- Prévoir des scénarios normaux et des dépassements de seuil.

Les essais devront permettre de tester progressivement 10, 25, 50 et 100 agents.

### 2.3. Communication MQTT

- Utiliser Eclipse Mosquitto comme broker MQTT.
- Configurer Mosquitto pour accepter les connexions depuis le réseau des UE (écoute non limitée à localhost, identifiants fictifs de laboratoire).
- Choisir et documenter le niveau de QoS MQTT utilisé.
- Valider avec la partie 6 l'emplacement du broker et de PostgreSQL (VM ou Kubernetes).
- Définir une convention commune pour les topics.
- Définir le format des messages.
- Configurer les clients MQTT.
- Vérifier la publication et la réception des messages.
- Gérer les erreurs de communication.

Convention proposée :

`reeferguard/containers/{container_id}/telemetry`

Toute modification doit être communiquée au membre 6.

### 2.4. Développement du backend

- Développer une API avec FastAPI.
- Recevoir et traiter les données MQTT.
- Utiliser PostgreSQL pour le stockage.
- Historiser les mesures.
- Permettre la consultation des données par conteneur.
- Mettre en place des règles de détection des dépassements de seuil.
- Générer des alertes selon les règles définies.
- Générer une alerte lorsqu'un conteneur cesse d'émettre au-delà d'un délai configurable.

### 2.5. Tests MIoT

- Vérifier la réception des messages.
- Vérifier la cohérence des données stockées.
- Mesurer le nombre de messages reçus par seconde.
- Mesurer le taux de livraison.
- Calculer le taux de livraison à partir des numéros de séquence, en tenant compte des doublons et des délais d'attente.
- Tester plusieurs nombres d'agents.
- Identifier les pertes de messages et les éventuelles saturations.

## 3. Contraintes techniques

- Utiliser Python pour les agents et le backend.
- Utiliser MQTT avec Mosquitto.
- Utiliser FastAPI pour l'API.
- Utiliser PostgreSQL pour le stockage.
- Maintenir un format de données commun.
- Distinguer le nombre d'agents applicatifs du nombre d'UE enregistrés sur le réseau 5G.
- Faire passer le trafic des agents par l'interface de l'UE (`uesimtun0`) avec la partie 3.
- Définir et documenter les seuils de température et d'humidité avec l'équipe.

## 4. Livrables attendus

- Agents IoT simulés.
- Configuration Mosquitto.
- Convention des topics MQTT.
- Format des messages documenté.
- API FastAPI fonctionnelle.
- Base PostgreSQL structurée.
- Système d'alertes.
- Résultats des tests MIoT.
- Règle d'alerte « terminal silencieux » et son paramètre de délai.

## 5. Critères de validation

- Les agents publient correctement leurs mesures.
- Le broker reçoit les messages.
- Le backend traite les données.
- Les données sont enregistrées dans PostgreSQL.
- Les alertes sont générées selon les règles définies.
- Les essais avec plusieurs nombres d'agents sont reproductibles.
