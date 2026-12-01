# PARTIE 2 : Déploiement du cœur du réseau 5G privé avec Open5GS

## 1. Objectif

Mettre en place le cœur d'un réseau 5G privé en mode Standalone (5G SA) à l'aide d'Open5GS.

Cette partie doit fournir un cœur 5G opérationnel auquel la simulation RAN et les équipements UE pourront se connecter.

## 2. Travaux à réaliser

### 2.1. Préparation d'Open5GS
- Étudier l'architecture du cœur 5G SA.
- Installer Open5GS dans l'environnement retenu.
- Identifier les dépendances et les besoins réseau.
- Documenter la méthode d'installation.

### 2.2. Configuration du cœur 5G
- Configurer les fonctions nécessaires au fonctionnement du cœur.
- Vérifier notamment les fonctions AMF, SMF, UPF, UDM et AUSF.
- Configurer les paramètres PLMN et les identifiants réseau communs.
- Configurer les paramètres nécessaires à l'établissement des sessions.
- Vérifier la communication entre les fonctions du cœur.

### 2.3. Gestion des abonnés
- Préparer les profils des abonnés de test.
- Configurer les identifiants nécessaires aux équipements UE.
- Définir les paramètres d'authentification.
- Documenter les profils et paramètres utilisés.

### 2.4. Vérifications
- Vérifier l'état des fonctions Open5GS.
- Examiner les journaux de fonctionnement.
- Vérifier les communications entre les composants.
- Préparer les informations nécessaires à l'intégration d'UERANSIM.

## 3. Contraintes techniques

- Utiliser Open5GS pour le cœur 5G SA.
- Maintenir une configuration cohérente avec UERANSIM.
- Documenter le PLMN, les identifiants et les paramètres réseau.
- Éviter les conflits de ports et de sous-réseaux avec les autres services.
- Ne pas modifier les paramètres communs sans concertation avec le membre responsable de la partie 3.

## 4. Livrables attendus

- Cœur 5G SA Open5GS opérationnel.
- Configuration des fonctions du cœur.
- Profils des abonnés de test.
- Documentation d'installation et de configuration.
- Résultats des premières vérifications.
- Liste des paramètres à communiquer au membre 3.

## 5. Critères de validation

- Les fonctions essentielles du cœur sont opérationnelles.
- Les paramètres réseau sont documentés.
- Les profils des abonnés sont disponibles.
- La personne chargée de faire la partie3 dispose des informations nécessaires pour connecter UERANSIM.
