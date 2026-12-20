# Guide principal : Infrastructure 5G-REEFERGUARD

## 1. Objectif

Ce document est le point de départ pour tous les membres de l'équipe. Il présente, dans l'ordre, les étapes nécessaires à la mise en place de l'infrastructure du projet 5G-REEFERGUARD.

Chaque étape indique les actions à réaliser et renvoie vers le guide détaillé correspondant. Il faut suivre les étapes dans l'ordre et vérifier chaque résultat avant de poursuivre.

## 2. Organisation des fichiers

```text
infrastructure/
├── GUIDE_INFRASTRUCTURE.md
├── terraform/
│   ├── main.tf
│   ├── create_vm.sh
│   ├── INSTRUCTIONS.md
│   └── .gitignore
└── ansible/
    ├── ansible.cfg
    ├── inventory.ini
    ├── site.yml
    └── GUIDE_CONFIGURATION.md
```

3. Étape 1 : Préparer l'environnement
Avant de commencer, vérifier la disponibilité des outils suivants.
Sur la machine hôte
- VirtualBox
- Terraform
- Git
Sur la machine virtuelle
- Ubuntu Server
- Une connexion Internet fonctionnelle
- Les ressources nécessaires au projet
Vérifier que la machine hôte et la machine virtuelle sont opérationnelles avant de poursuivre.

4. Étape 2 : Récupérer le dépôt GitHub
Sur la machine hôte, récupérer le dépôt :
git clone https://github.com/kossibihaho/5G-REEFERGUARD.git
cd 5G-REEFERGUARD


Vérifier :
git status
git branch

Cette copie sera utilisée pour les opérations Terraform.

5. Étape 3 : Créer la machine virtuelle avec Terraform
Objectif : créer la machine virtuelle Ubuntu qui accueillera l'environnement du projet.

Les fichiers Terraform se trouvent dans :
infrastructure/terraform/


Consulter impérativement le guide détaillé avant toute opération :

Guide de création de la machine virtuelle avec Terraform
Le guide explique comment :
1. Préparer Terraform.
2. Initialiser le projet.
3. Vérifier la configuration.
4. Examiner le plan d'exécution.
5. Créer la machine virtuelle.
6. Vérifier son état.
Ne pas passer à l'étape suivante tant que la machine virtuelle ne démarre pas correctement.
6. Étape 4 — Accéder à Ubuntu et récupérer le dépôt
Démarrer la machine virtuelle et ouvrir une session Ubuntu.

Vérifier le système et la connexion réseau :
hostname
whoami
ip -br addr
ping -c 4 github.com

Installer les outils nécessaires (Git, Ansible, serveur SSH) :
sudo apt update
sudo apt install -y git ansible openssh-server


Récupérer le dépôt dans la machine virtuelle :
git clone https://github.com/kossibihaho/5G-REEFERGUARD.git
cd 5G-REEFERGUARD


Si le dépôt existe déjà :
cd ~/5G-REEFERGUARD
git pull origin main


Vérifier la présence des fichiers Ansible :
ls infrastructure/ansible/


7. Étape 5 : Configurer Ubuntu avec Ansible
Objectif : automatiser l'installation et la configuration des outils nécessaires au projet.

Les fichiers Ansible sont situés dans :
infrastructure/ansible/


Le playbook principal est :
infrastructure/ansible/site.yml


Avant de lancer les opérations, consulter le guide détaillé :

Guide de configuration de la machine virtuelle avec Ansible
Ce guide présente :
1. La vérification de l'installation d'Ansible.
2. La configuration de l'inventaire.
3. La vérification de la connectivité.
4. La validation de la syntaxe du playbook.
5. L'exécution du playbook.
6. La vérification des installations.
Ne pas modifier le playbook sans prévenir les autres membres de l'équipe.

8. Étape 6 : Vérifier l'environnement installé
Après l'exécution du playbook Ansible, vérifier les outils installés.
Docker et Docker Compose
docker --version
docker compose version


Kubernetes et Minikube
kubectl version --client
minikube version


Outils système
python3 --version
git --version
ffmpeg -version


Services
sudo systemctl status mosquitto
sudo systemctl status postgresql


Ressources disponibles
free -h
df -h
nproc

En cas d'erreur, identifier et corriger le problème avant de continuer.

9. Étape 7 : Déployer les composants du projet
Une fois l'environnement de base opérationnel, poursuivre avec les composants fonctionnels de 5G-REEFERGUARD.

Ordre général de réalisation :
1. Déployer et configurer le cœur 5G SA avec Open5GS.
2. Mettre en place la simulation RAN et les équipements avec UERANSIM.
3. Vérifier l'enregistrement des équipements et la connectivité.
4. Mettre en place la communication MIoT avec MQTT.
5. Développer et déployer le backend de supervision des conteneurs.
6. Mettre en place les flux vidéo eMBB.
7. Déployer les services applicatifs sur Kubernetes/Minikube.
8. Mettre en place la supervision et les tableaux de bord.
9. Réaliser les scénarios de tests et les mesures QoS.
Chaque composant devra disposer de son propre guide détaillé. Les liens vers ces guides seront ajoutés ici au fur et à mesure de leur création.
10. Règles de travail en équipe
Pour garantir un environnement cohérent entre les membres :

- Toujours récupérer les dernières modifications avant de commencer :
git pull origin main


- Ne pas modifier les fichiers communs sans informer l'équipe.
- Ne jamais publier de mots de passe, clés privées ou autres secrets dans Git.
- Documenter les modifications importantes.
- Vérifier les commandes avant de les exécuter.
- Signaler les erreurs en partageant les messages complets.
- Vérifier le résultat de chaque étape avant de poursuivre.
Avant de partager ses modifications :
git status
git add .
git commit -m "Description des modifications"
git push origin main


11. Récapitulatif du parcours
Ordre	Opération	Guide à consulter
1	Préparer l'environnement	Section 3
2	Récupérer le dépôt sur la machine hôte	Section 4
3	Créer la machine virtuelle	Guide Terraform
4	Accéder à Ubuntu et récupérer le dépôt	Section 6
5	Configurer Ubuntu automatiquement	Guide Ansible
6	Vérifier les installations	Section 8
7	Déployer les composants 5G et applicatifs	README.md (section 5) et docs/ par partie
8	Réaliser les tests et mesures QoS	Documentation des tests

Consigne finale : chaque membre doit commencer par ce guide principal, puis consulter le guide spécialisé indiqué à chaque étape. Cela permet à toute l'équipe de suivre la même procédure sans se perdre dans les différents dossiers du dépôt.
