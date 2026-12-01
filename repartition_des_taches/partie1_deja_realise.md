# PARTIE 1 — Travaux déjà réalisés : infrastructure et environnement de base

## 1. Objectif

Cette partie récapitule les travaux d'infrastructure déjà effectués avant la répartition des tâches restantes.

Ces travaux constituent le socle commun sur lequel les cinq autres parties du projet vont s'appuyer.

Ils ne doivent pas être recommencés inutilement.

## 2. Environnement de virtualisation

- Création de la machine virtuelle Ubuntu Server avec VirtualBox.
- Configuration des ressources de la machine virtuelle.
- Installation et configuration initiale d'Ubuntu Server.
- Vérification de l'accès réseau et de la connexion Internet.

## 3. Automatisation avec Terraform

- Organisation du dossier `infrastructure/terraform/`.
- Préparation des fichiers Terraform.
- Mise en place des éléments nécessaires à la création de la machine virtuelle.
- Documentation de la procédure dans `infrastructure/terraform/INSTRUCTIONS.md`.

## 4. Automatisation avec Ansible

- Organisation du dossier `infrastructure/ansible/`.
- Préparation de l'inventaire et de la configuration Ansible.
- Création du playbook principal `site.yml`.
- Vérification de la syntaxe du playbook.
- Exécution réussie du playbook.
- Installation automatisée des outils et services prévus.

## 5. Outils installés et vérifiés

- Docker Engine.
- Docker Compose.
- kubectl.
- Minikube (installé, mais le cluster reste à démarrer et à tester).
- Mosquitto.
- PostgreSQL.
- Python.
- Git.
- FFmpeg.

## 6. Documentation créée

- Guide Terraform.
- Guide de configuration Ansible.
- Guide général d'infrastructure `infrastructure/GUIDE_INFRASTRUCTURE.md`.

## 7. Organisation du dépôt

- Création du dépôt GitHub `5G-REEFERGUARD`.
- Organisation des dossiers d'infrastructure.
- Mise en place de la structure documentaire.
- Préparation de la répartition des tâches de l'équipe.

## 8. État d'avancement

Les éléments ci-dessus ont été réalisés ou installés et vérifiés selon les tests déjà effectués.

Certains outils installés, notamment Minikube, nécessitent encore leur mise en service pour les besoins des prochaines étapes.

**Important :** cette partie constitue un état des travaux antérieurs. Elle ne représente pas une mission supplémentaire à attribuer à un membre.
