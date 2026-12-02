# PARTIE 2 : Déploiement du cœur du réseau 5G privé avec Open5GS

## 1. Objectif

Mettre en place le cœur d'un réseau 5G privé en mode Standalone (5G SA) à l'aide d'Open5GS.

Cette partie doit fournir un cœur 5G opérationnel auquel la simulation RAN et les équipements UE pourront se connecter.

## 2. Travaux à réaliser

### 2.1. Préparation d'Open5GS
- Étudier l'architecture du cœur 5G SA.
- Installer Open5GS directement sur la VM (conformément au schéma du cahier des charges, hors Kubernetes) et documenter ce choix.
- Identifier les dépendances et les besoins réseau.
- Documenter la méthode d'installation.

### 2.2. Configuration du cœur 5G
- Configurer les fonctions nécessaires au fonctionnement du cœur.
- Vérifier notamment les fonctions AMF, SMF, UPF, UDM, AUSF, NRF et NSSF (le NSSF est nécessaire au Network Slicing).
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

### 2.5. Network Slicing (S-NSSAI) et accès au réseau de données
- Configurer deux slices : eMBB (SST 1) et MIoT (SST 3), dans l'AMF et le NSSF.
- Associer chaque slice à un DNN et à un sous-réseau distincts (par exemple `internet` pour eMBB et `miot` pour MIoT).
- Créer les abonnés de test avec la slice autorisée correspondante.
- Configurer le forwarding IPv4 et le NAT pour que le trafic des UE atteigne le réseau de données (avec la partie 3).
- Vérifier ce qui est réellement supporté par la version installée et ne documenter que ce qui est observé (critère CA-05).
- Créer un rôle Ansible (`infrastructure/ansible/roles/open5gs`) pour MongoDB et Open5GS ; utiliser une version de MongoDB supportée par Ubuntu 24.04 (à vérifier dans la documentation d'Open5GS).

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
- Configuration des slices (SST, DNN, sous-réseaux) et liste des abonnés par slice.
- Rôle Ansible d'installation d'Open5GS.

## 5. Critères de validation

- Les fonctions essentielles du cœur sont opérationnelles.
- Les paramètres réseau sont documentés.
- Les profils des abonnés sont disponibles.
- La personne chargée de faire la partie3 dispose des informations nécessaires pour connecter UERANSIM.
- Les deux slices (SST 1 et SST 3) sont configurées et leur comportement réel est vérifié.
