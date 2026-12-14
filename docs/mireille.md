# Partie 2 : déploiement du cœur 5G privé avec Open5GS

Ce document décrit comment le cœur de réseau 5G Standalone du projet 5G-REEFERGUARD a été installé,
configuré et vérifié : MongoDB, Open5GS, les deux tranches réseau (eMBB et MIoT) et les abonnés de test.

> **Mise à jour du 14/12/2026** : lors de l'intégration avec la partie 3, l'interface de la tranche MIoT
> a été renommée `ogstun2` (au lieu de `ogstun3`) et les fichiers de configuration des UE ont été conservés
> sous leur nom d'origine. Ces changements sont signalés dans les sections concernées.

---

## 1. Environnement de travail

| Élément | Valeur |
|---|---|
| Machine virtuelle | `REEFERGUARD-VM01` (VirtualBox) |
| Système | Ubuntu Server 24.04.5 LTS |
| Processeur de l'hôte | Intel Core i5-8300H |
| Mémoire | environ 8 Go |
| Disque | environ 79 Go |
| Adresse de la VM (réseau NAT) | `10.0.2.15` |

Logiciels utilisés :

| Logiciel | Version | Rôle |
|---|---|---|
| Open5GS | 2.8.0 | Cœur de réseau 5G (AMF, SMF, UPF, etc.) |
| MongoDB | 4.4.18 | Base des abonnés, exécutée dans Docker |
| Open5GS WebUI | fournie avec Open5GS 2.8.0 | Gestion des abonnés |
| UERANSIM | voir la partie 3 | gNodeB et UE simulés |

> **Prérequis du banc** : sur un hôte Windows, VirtualBox doit utiliser VT-x, et non Hyper-V. Sinon, la VM
> se fige sous charge. Voir `docs/partie3-acces-5g.md`, §9.

---

## 2. MongoDB dans Docker

L'installation native de MongoDB a échoué avec l'erreur `Illegal instruction` : la version installée
demandait des instructions que le processeur de la VM ne fournissait pas. MongoDB 4.4.18 tourne donc
dans un conteneur Docker :

```bash
docker run -d --name reeferguard-mongodb --restart unless-stopped \
  -p 27017:27017 -v reeferguard-mongo-data:/data/db mongo:4.4.18
```

Ce choix permet :

- d'isoler MongoDB du reste du système ;
- de conserver les données dans le volume `reeferguard-mongo-data` ;
- de rendre la base accessible sur le port 27017 ;
- de redémarrer la base automatiquement avec la machine.

La connexion à la base a été vérifiée avec une commande de test MongoDB.

---

## 3. Open5GS

Open5GS 2.8.0 a été installé depuis son dépôt officiel. Le rôle Ansible
`infrastructure/ansible/roles/open5gs` reproduit cette installation, avec MongoDB et les configurations :

```bash
cd infrastructure/ansible
ansible-playbook open5gs.yml --ask-become-pass
```

Fonctions du cœur utilisées :

| Fonction | Rôle |
|---|---|
| AMF | Enregistrement et mobilité des UE |
| SMF | Gestion des sessions PDU |
| UPF | Acheminement du trafic des utilisateurs |
| AUSF | Authentification |
| UDM | Gestion des données des abonnés |
| UDR | Stockage des données des abonnés |
| NRF | Découverte des fonctions réseau |
| NSSF | Sélection des tranches réseau |

L'état de chaque service a été vérifié avec `systemctl`.

---

## 4. Network Slicing

Deux tranches réseau correspondent aux deux familles de services du projet :

| Tranche | SST | DNN | Plage d'adresses | Passerelle (UPF) | Interface |
|---|---|---|---|---|---|
| eMBB (vidéo) | 1 | `internet` | `10.45.0.0/16` | `10.45.0.1` | `ogstun` |
| MIoT (capteurs) | 3 | `miot` | `10.46.0.0/16` | `10.46.0.1` | `ogstun2` |

Ces deux interfaces sont les points de sortie des tranches au niveau de l'UPF.

> **Mise à jour du 14/12** : l'interface MIoT s'appelait `ogstun3` lors du déploiement initial. Elle a été
> renommée `ogstun2` pour s'aligner sur la partie 3 (plan d'adressage, essais et règles `tc`).

Fichiers de configuration (`5g-network/open5gs/config/`) :

| Fichier | Contenu |
|---|---|
| `amf.yaml` | PLMN 999/70, TAC 1, tranches prises en charge (S-NSSAI) |
| `nssf.yaml` | Sélection des tranches |
| `smf.yaml` | Association des tranches aux DNN, plages d'adresses |
| `upf.yaml` | Réseaux des utilisateurs et interfaces de sortie |

---

## 5. Open5GS WebUI

La WebUI est construite à partir du code source d'Open5GS et écoute sur le port 9999 :

```bash
cd ~/open5gs-2.8.0/webui
HOSTNAME=0.0.0.0 PORT=9999 npm run dev
```

Depuis l'hôte, on y accède par une redirection du port 9999 dans VirtualBox. Elle permet de créer les
abonnés, de saisir leur IMSI, leurs clés K et OPc et leur champ AMF, et de les associer à leur tranche et
à leur DNN. Détails d'installation : `docs/open5gs/WEBUI_SETUP.md`.

---

## 6. Abonnés de test

| Paramètre | Abonné eMBB | Abonné MIoT |
|---|---|---|
| IMSI | `999700000000001` | `999700000000002` |
| AMF | `8000` | `8000` |
| SST | 1 | 3 |
| DNN | `internet` | `miot` |
| Type de session | IPv4v6 | IPv4 |
| 5QI | 9 | 9 |
| ARP | 8 | 8 |

Les paramètres d'authentification (K, OPc) ont été enregistrés dans la base pour permettre
l'enregistrement des UE simulés.

---

## 7. Premier raccordement avec UERANSIM

Le cœur a été testé avec un gNodeB et deux UE UERANSIM. Pour ce premier test, la configuration du
gNodeB était la suivante :

| Paramètre | Valeur |
|---|---|
| MCC / MNC | 999 / 70 |
| NCI | `0x000000010` |
| TAC | 1 |
| Adresses de liaison, NGAP et GTP | `127.0.0.1` |
| AMF | `127.0.0.5`, port 38412 |
| Tranches déclarées | SST 1 et SST 3 |

Commandes de lancement utilisées :

```bash
sudo /opt/UERANSIM/build/nr-gnb -c 5g-network/ueransim/config/gnb.yaml
sudo /opt/UERANSIM/build/nr-ue  -c 5g-network/ueransim/config/ue-embb.yaml
sudo /opt/UERANSIM/build/nr-ue  -c 5g-network/ueransim/config/ue-miot.yaml
```

La connexion NG entre le gNodeB et l'AMF s'est établie. Les deux UE se sont enregistrés et ont ouvert
leur session PDU.

> **Configuration actuelle** : la partie 3 place chaque UE dans son propre espace de noms réseau, relié
> au gNodeB par le pont `br-ran` (`10.200.0.1`). Le lancement se fait avec
> `sudo 5g-network/ueransim/ran-start.sh start`. Voir `docs/partie3-acces-5g.md`.

---

## 8. Sessions PDU observées

Les journaux du SMF confirment l'établissement des deux sessions :

| UE | SUPI | DNN | Adresse IPv4 | Interface côté UE |
|---|---|---|---|---|
| eMBB | `imsi-999700000000001` | `internet` | `10.45.0.3` | `uesimtun0` |
| MIoT | `imsi-999700000000002` | `miot` | `10.46.0.3` | `uesimtun1` |

Le SMF gérait alors deux sessions. Ces résultats confirment :

- l'enregistrement des deux UE ;
- la prise en charge des deux tranches (S-NSSAI) ;
- l'association de chaque UE à son DNN ;
- l'attribution d'une adresse IPv4 dans la plage de chaque tranche.

---

## 9. Fichiers versionnés

| Fichier | Contenu |
|---|---|
| `5g-network/open5gs/config/amf.yaml`, `nssf.yaml`, `smf.yaml`, `upf.yaml` | Configurations du cœur |
| `infrastructure/ansible/open5gs.yml`, `roles/open5gs/` | Déploiement automatisé |
| `docs/open5gs/WEBUI_SETUP.md` | Installation et lancement de la WebUI |
| `docs/open5gs/README.md`, `docs/open5gs/TESTING.md` | Documentation et tests du cœur |

> **Mise à jour du 14/12** : les fichiers `ue-embb.example.yaml` et `ue-miot.example.yaml` n'ont pas été
> retenus lors de l'intégration. Les fichiers `ue-embb.yaml` et `ue-miot.yaml` restent dans le dépôt, car les
> scripts de la partie 3 en dépendent. Leurs clés sont les valeurs de test publiques des exemples
> d'UERANSIM et d'Open5GS : aucun secret réel n'est versionné.

---

## 10. État d'avancement

**Opérationnel et vérifié :**

- Open5GS 2.8.0 installé, avec un déploiement Ansible.
- MongoDB 4.4.18 dans Docker.
- WebUI accessible pour gérer les abonnés.
- Tranches eMBB (SST 1, `internet`) et MIoT (SST 3, `miot`) configurées.
- Connexion NG du gNodeB, enregistrement des deux UE, sessions PDU établies.
- Adresses IPv4 distinctes dans la plage de chaque tranche.
- Configurations et documentation sur GitHub.

**Plan utilisateur de bout en bout** : ce point restait à vérifier lors du déploiement initial. Il a
depuis été validé par la partie 3 : ping, HTTP et MQTT dans les deux sens (expérience 1), flux vidéo
jusqu'au récepteur, essai `tc` à 15 Mbit/s avec deux UE simultanés.

**Reste à faire pour la partie 2** (relevé lors de l'audit du 14/12) :

- Créer l'interface `ogstun2` et son adresse `10.46.0.1/16` dans le rôle Ansible (Open5GS ne configure que `ogstun`).
- Activer le routage IPv4 (`net.ipv4.ip_forward=1`) dans ce même rôle.
- Limiter MongoDB à l'adresse locale (`127.0.0.1:27017`).
- Automatiser la création des deux abonnés de test.
- Remplacer `ogstun3` par `ogstun2` dans `docs/open5gs/TESTING.md`.
