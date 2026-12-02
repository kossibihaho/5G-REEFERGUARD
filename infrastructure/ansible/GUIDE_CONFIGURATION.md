# GUIDE DE CONFIGURATION ANSIBLE
## Projet 5G-REEFERGUARD

---

## 1. Présentation

Ce guide décrit la configuration et l'utilisation d'Ansible pour
préparer l'environnement système du projet 5G-REEFERGUARD.

Ansible automatise la préparation de la VM Ubuntu Server 24.04
en installant les outils nécessaires à la réalisation du projet.

L'exécution est locale : Ansible configure directement la VM
sur laquelle il est installé.

## 2. Architecture des fichiers

Le dossier ansible contient trois fichiers de configuration
et ce guide :

- ansible.cfg : configuration générale d'Ansible.
- inventory.ini : définition de la machine cible.
- site.yml : playbook principal d'installation.
- GUIDE_CONFIGURATION.md : documentation de la procédure.

## 3. Prérequis

La machine doit disposer des éléments suivants :

- Ubuntu Server 24.04 LTS.
- Python 3.
- Ansible Core.
- Une connexion Internet.
- Un compte utilisateur disposant des droits sudo.
- Un espace disque suffisant pour les installations.

Vérifier les versions :

    python3 --version
    ansible --version

## 4. Rôle des fichiers

### 4.1 ansible.cfg

Ce fichier définit les paramètres généraux d'Ansible :

- Le chemin de l'inventaire.
- La désactivation de la vérification des clés SSH.
- La désactivation des fichiers de reprise.
- L'interpréteur Python.
- L'élévation des privilèges avec sudo.

### 4.2 inventory.ini

L'inventaire définit la machine cible.

Dans notre configuration, Ansible travaille localement :

    [local]
    localhost ansible_connection=local ansible_python_interpreter=/usr/bin/python3

Aucune connexion SSH n'est nécessaire.

### 4.3 site.yml

Le playbook principal automatise la préparation de la VM.

Il réalise notamment les opérations suivantes :

1. Mise à jour du cache APT.
2. Mise à niveau des paquets Ubuntu.
3. Installation des outils système.
4. Installation des outils réseau.
5. Installation de Python et de ses dépendances.
6. Configuration du fuseau horaire.
7. Ajout du dépôt officiel Docker.
8. Installation de Docker Engine et Docker Compose.
9. Installation de kubectl.
10. Installation de Minikube.
11. Installation de FFmpeg.
12. Installation de Mosquitto.
13. Installation de PostgreSQL.
14. Activation des services Mosquitto et PostgreSQL.
15. Vérification des versions des outils installés.

## 5. Exécution du playbook

Se placer dans le répertoire principal du projet :

    cd ~/5G-REEFERGUARD

### 5.1 Vérifier la syntaxe

    ansible-playbook -i infrastructure/ansible/inventory.ini infrastructure/ansible/site.yml --syntax-check

Résultat attendu :

    playbook: infrastructure/ansible/site.yml

### 5.2 Vérifier la connexion locale

    ansible -i infrastructure/ansible/inventory.ini local -m ping

Résultat attendu :

    localhost | SUCCESS => {
        "changed": false,
        "ping": "pong"
    }

### 5.3 Exécuter le playbook

    ansible-playbook -i infrastructure/ansible/inventory.ini infrastructure/ansible/site.yml --ask-become-pass

Saisir le mot de passe sudo lorsque cela est demandé.

### 5.4 Comprendre le résultat

À la fin de l'exécution, Ansible affiche un récapitulatif :

- ok : tâche exécutée sans modification.
- changed : tâche ayant apporté une modification.
- failed : tâche ayant échoué.
- unreachable : machine cible inaccessible.
- skipped : tâche ignorée.

Une exécution réussie doit se terminer avec :

    failed=0
    unreachable=0

## 6. Vérification après installation

### Docker

    docker --version
    docker compose version
    sudo docker run hello-world

### Kubernetes

    kubectl version --client
    minikube version

### Outils de développement et de réseau

    python3 --version
    git --version
    ffmpeg -version
    iperf3 --version

### Mosquitto

    sudo systemctl status mosquitto --no-pager

### PostgreSQL

    sudo pg_lsclusters
    sudo -u postgres psql -c "SELECT version();"

## 7. Dépannage

### Erreur de permissions

Vérifier que le compte possède les droits sudo :

    sudo -v

### Erreur de syntaxe du playbook

Exécuter :

    ansible-playbook -i infrastructure/ansible/inventory.ini infrastructure/ansible/site.yml --syntax-check

### Vérifier l'état de Docker

    sudo systemctl status docker --no-pager

### Vérifier Mosquitto

    sudo systemctl status mosquitto --no-pager

### Vérifier PostgreSQL

    sudo pg_lsclusters

### Afficher les détails d'une exécution

    ansible-playbook -i infrastructure/ansible/inventory.ini infrastructure/ansible/site.yml -vv

## 8. Architecture cible du projet

La préparation de la VM constitue la première étape du projet.

Les composants seront ensuite déployés selon l'architecture suivante :

### Réseau 5G

- Open5GS : cœur de réseau 5G Standalone.
- UERANSIM : simulation du gNodeB et des équipements utilisateurs.

### Applications MIoT

- Mosquitto : communication MQTT.
- FastAPI : backend applicatif.
- PostgreSQL : stockage des données des conteneurs frigorifiques.

### Applications eMBB

- FFmpeg : génération des flux vidéo.
- iPerf3 : évaluation des performances réseau.

### Supervision

- Prometheus : collecte des métriques.
- Grafana : visualisation des performances.

### Orchestration

- Docker et Docker Compose : conteneurisation.
- Minikube et kubectl : orchestration Kubernetes locale.

Ces composants ne sont pas tous installés par le playbook actuel.
Leur déploiement sera réalisé dans les étapes suivantes du projet.

## 9. Bonnes pratiques

- Conserver les fichiers Ansible dans le dossier ansible.
- Vérifier la syntaxe avant chaque exécution.
- Ne pas stocker de mots de passe dans les fichiers du dépôt.
- Documenter les modifications apportées au playbook.
- Vérifier les services après chaque installation.
- Privilégier les tâches idempotentes.
- Effectuer les déploiements progressivement afin de surveiller
  les ressources disponibles de la VM.

---

Projet : 5G-REEFERGUARD
Système : Ubuntu Server 24.04 LTS
Automatisation : Ansible
Mode d'exécution : Local
