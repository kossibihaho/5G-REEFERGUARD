# PARTIE 6 : Intégration, Kubernetes, supervision et évaluation QoS

## 1. Objectif

Assurer l'intégration des composants développés dans les parties 2 à 5, mettre en place l'orchestration applicative et la supervision, puis organiser l'évaluation des performances du système.

Cette partie coordonne les essais finaux et garantit que les résultats répondent aux objectifs du cahier des charges.

> Répartition : le dossier d'adressage et de routage, le test E0, les règles `tc` et les mesures réseau de la campagne sont réalisés par la partie 3. La partie 6 en garde la coordination, l'intégration et l'analyse.

## 2. Travaux à réaliser

### 2.1. Intégration des composants

- Recenser les composants développés par les membres.
- Vérifier leurs dépendances.
- Définir les paramètres de communication entre les services.
- Vérifier les ports, adresses et noms de services.
- Valider le dossier d'adressage et de routage rédigé par la partie 3, y compris la jonction avec le réseau de Minikube.
- Décider avec les parties 2 et 4 de l'emplacement de Mosquitto et de PostgreSQL (VM ou Minikube) et documenter ce choix.
- Intégrer le trafic MIoT et les flux eMBB.
- Préparer les scénarios d'intégration.
- Documenter la procédure de démarrage de l'ensemble.

### 2.2. Orchestration Kubernetes

- Démarrer et vérifier le cluster Minikube.
- Préparer les manifests Kubernetes nécessaires.
- Déployer les services applicatifs compatibles avec la conteneurisation.
- Configurer les Deployments et Services.
- Configurer les paramètres de communication entre services.
- Vérifier l'état des pods et des services.
- Documenter les procédures de déploiement et de suppression.

L'orchestration Kubernetes concerne principalement les services applicatifs et de supervision. Le déploiement du cœur 5G et de la RAN reste coordonné avec les membres 2 et 3.

### 2.3. Supervision

- Mettre en place Prometheus.
- Mettre en place Grafana.
- Collecter les métriques disponibles.
- Préparer des tableaux de bord.
- Suivre l'utilisation CPU et RAM.
- Suivre les métriques applicatives MIoT.
- Suivre les métriques des flux vidéo.
- Centraliser les résultats des scénarios.

### 2.4. Plan d'évaluation QoS

**Expérience E0 — Enregistrement massif d'UE (exécutée par la partie 3)**

- Augmenter progressivement le nombre d'UE UERANSIM enregistrés.
- Reporter le maximum validé, distinct du nombre d'agents applicatifs.

**Expérience E1 : Capacité MIoT**

- Tester 10, 25, 50 et 100 agents.
- Mesurer les messages reçus par seconde.
- Mesurer le taux de livraison.
- Observer les ressources consommées.

**Expérience E2 : Charge eMBB**

- Tester 1, 2 et 4 flux vidéo ou davantage selon les ressources.
- Mesurer le débit utilisé.
- Observer les pertes de paquets.
- Observer la stabilité des flux.

**Expérience E3 : Coexistence**

- Faire fonctionner simultanément les agents MIoT et les flux vidéo.
- Observer l'effet du trafic vidéo sur la réception des messages.
- Observer l'effet du trafic MIoT sur les flux vidéo.

**Expérience E4 : Comparaison des politiques de trafic**

- Comparer des conditions de trafic partagé et différencié.
- Comparer trois configurations avec la même charge : trafic partagé, différenciation logique (slices/DNN) et règles Linux `tc` (préparées par la partie 3).
- Documenter les règles appliquées.
- Ne pas présenter une différenciation réalisée avec `tc` comme une fonctionnalité de slicing 5G réellement déployée.

### 2.5. Analyse des résultats

- Répéter chaque scénario au moins trois fois lorsque les ressources le permettent.
- Conserver les paramètres de chaque expérience.
- Utiliser un gabarit de fiche d'essai (dans `experiments/`) : configuration, durée, nombre d'UE, d'agents et de flux.
- Comparer les résultats.
- Identifier les limites de la plateforme.
- Présenter les résultats sous forme de tableaux et de graphiques.
- Distinguer les mesures réseau des mesures applicatives.

La latence est un indicateur complémentaire. Elle ne constitue pas l'objectif central de l'évaluation.

### 2.6. Gestion du dépôt et suivi
- Ajouter le cahier des charges dans `docs/`.
- Rédiger un tableau de correspondance entre les critères CA-01 à CA-11 et les parties.
- Rédiger `docs/PLANNING.md` : planning sur cinq semaines et nom du responsable de chaque partie.
- Ajouter dans le `.gitignore` une exception pour les journaux d'essais (`!experiments/**/*.log`).

## 3. Métriques à collecter

| Domaine | Métriques |
|---|---|
| MIoT | Nombre d'agents, messages/s, taux de livraison |
| eMBB | Nombre de flux, débit, pertes de paquets |
| Réseau | Débit, pertes, connectivité, latence complémentaire |
| Infrastructure | CPU, RAM, stockage |
| Application | Réception MQTT, traitement API, disponibilité |

## 4. Contraintes techniques

- Utiliser Kubernetes/Minikube pour l'orchestration applicative prévue.
- Utiliser Prometheus et Grafana pour la supervision.
- Utiliser des outils de mesure adaptés.
- Conserver les mêmes paramètres lors des comparaisons.
- Répéter les essais et documenter leurs conditions.
- Ne pas inventer de résultats.
- Ne pas attribuer une amélioration à une technologie qui n'a pas été effectivement mise en œuvre.
- Tenir compte des limites matérielles de la machine virtuelle.

## 5. Livrables attendus

- Fichiers de déploiement Kubernetes.
- Services applicatifs intégrés.
- Configuration Prometheus.
- Tableaux de bord Grafana.
- Plan de tests QoS.
- Résultats des expériences E1 à E4.
- Tableaux et graphiques comparatifs.
- Analyse des résultats et des limites.
- Procédure de démonstration finale.
- Gabarit de fiche d'essai et tableau de correspondance CA-01 à CA-11.

## 6. Critères de validation

- Les composants MIoT et eMBB fonctionnent ensemble.
- Les services applicatifs sont déployables sur Minikube.
- Les métriques utiles sont collectées.
- Les tableaux de bord présentent les résultats.
- Les expériences sont reproductibles.
- Les résultats permettent d'évaluer le comportement du système selon le nombre d'équipements et de flux.

## 7. Collaboration

- Travailler avec la personne qui fait la partie 2 pour les informations du cœur 5G.
- Travailler avec la personne qui fait la partie 3 pour la connectivité RAN et UE.
- Se coordonner avec la partie 3 pour les tâches reprises (adressage, E0, règles `tc`, mesures réseau).
- Travailler avec la personne qui fait la partie 4 pour les métriques MIoT.
- Travailler avec la personne qui fait la partie 5 pour les métriques eMBB.
- Coordonner l'intégration et la démonstration finale.
