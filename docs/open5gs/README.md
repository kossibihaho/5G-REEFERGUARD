# Déploiement du cœur de réseau privé 5G avec Open5GS

## 1. Présentation

Ce dossier contient les ressources nécessaires au déploiement du cœur de réseau privé 5G du projet 5G-REEFERGUARD.

Le cœur 5G est basé sur Open5GS et intègre une architecture permettant de gérer plusieurs Network Slices :

- eMBB (Enhanced Mobile Broadband) : destiné aux applications nécessitant un débit élevé.
- MIoT (Massive Internet of Things) : destiné à la connexion d'un grand nombre d'objets connectés.

L'installation et la configuration du cœur réseau sont automatisées à l'aide d'Ansible.

## 2. Architecture et composants

Les principaux composants utilisés sont :

| Composant | Fonction |
|---|---|
| Open5GS AMF | Gestion des accès et de la mobilité |
| Open5GS SMF | Gestion des sessions PDU |
| Open5GS UPF | Acheminement du trafic utilisateur |
| Open5GS NSSF | Sélection des Network Slices |
| Open5GS NRF | Registre des fonctions réseau |
| MongoDB | Stockage des données des abonnés |
| Open5GS WebUI | Interface de gestion des abonnés |
| UERANSIM | Simulation du gNodeB et des équipements utilisateurs |

## 3. Prérequis

Environnement recommandé :

- Ubuntu Server 24.04 LTS.
- 4 processeurs virtuels minimum.
- 8 Go de RAM recommandés.
- 40 Go d'espace disque minimum.
- Connexion Internet.
- Droits sudo.
- Docker Engine.
- Ansible.

Les ressources peuvent être adaptées selon les capacités de la machine.

## 4. Récupération du projet

Cloner le dépôt :

```bash
git clone https://github.com/kossibihaho/5G-REEFERGUARD.git
cd 5G-REEFERGUARD
```

Si le travail n'est pas encore fusionné dans `main`, utiliser temporairement la branche :

```bash
git checkout feature/partie2-open5gs-core
```

Après intégration, utiliser la branche principale :

```bash
git checkout main
git pull origin main
```

## 5. Installation d'Ansible

Mettre à jour les dépôts :

```bash
sudo apt update
```

Installer Ansible :

```bash
sudo apt install -y ansible
```

Vérifier l'installation :

```bash
ansible --version
```

## 6. Déploiement automatisé d'Open5GS

Les fichiers Ansible sont organisés dans :

```text
infrastructure/ansible/
├── ansible.cfg
├── inventory.ini
├── open5gs.yml
└── roles/
    └── open5gs/
        ├── defaults/
        ├── handlers/
        └── tasks/
```

Se placer dans le répertoire Ansible :

```bash
cd infrastructure/ansible
```

Vérifier la syntaxe du playbook :

```bash
ansible-playbook --syntax-check -i inventory.ini open5gs.yml
```

Lancer le déploiement :

```bash
ansible-playbook -i inventory.ini open5gs.yml --ask-become-pass
```

Le playbook est destiné à être exécuté localement sur la machine Ubuntu à configurer.

Il automatise
