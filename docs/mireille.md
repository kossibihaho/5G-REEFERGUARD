5G-REEFERGUARD
PARTIE 2 – DÉPLOIEMENT DU CŒUR DE RÉSEAU 5G PRIVÉ AVEC OPEN5GS

1. ENVIRONNEMENT DE TRAVAIL

Le déploiement du cœur de réseau 5G privé a été réalisé sur une machine virtuelle Ubuntu Server 24.04.5 LTS, nommée REEFERGUARD-VM01.

Caractéristiques de l'environnement :
- Système d'exploitation : Ubuntu Server 24.04.5 LTS.
- Processeur : Intel Core i5-8300H.
- Mémoire RAM : environ 8 Go.
- Espace disque : environ 79 Go.
- Adresse IP de la VM sur le réseau NAT : 10.0.2.15.
- Plateforme de virtualisation : VirtualBox.

Les principaux composants logiciels utilisés sont :
- Open5GS 2.8.0 : implémentation open source du cœur de réseau 5G.
- UERANSIM : simulateur open source du réseau d'accès 5G (gNodeB) et des équipements utilisateurs (UE).
- MongoDB 4.4.18 : base de données utilisée par Open5GS pour stocker les informations des abonnés.
- Docker : utilisé pour exécuter MongoDB, en raison d'une incompatibilité de la version native de MongoDB avec les instructions processeur disponibles dans la machine virtuelle.
- Open5GS WebUI : interface web utilisée pour gérer les abonnés et leurs paramètres.

2. INSTALLATION ET CONFIGURATION DE MONGODB

L'installation native de MongoDB a rencontré une incompatibilité liée aux instructions processeur disponibles dans la machine virtuelle. L'exécution de mongod provoquait une erreur « Illegal instruction ».

Pour contourner cette limitation, MongoDB 4.4.18 a été déployé dans un conteneur Docker.

Le conteneur a été créé avec la commande suivante :

docker run -d --name reeferguard-mongodb --restart unless-stopped -p 27017:27017 -v reeferguard-mongo-data:/data/db mongo:4.4.18

Cette configuration permet :
- D'exécuter MongoDB dans un environnement isolé.
- De conserver les données dans un volume Docker nommé reeferguard-mongo-data.
- De rendre le service accessible sur le port 27017.
- De redémarrer automatiquement le conteneur après un redémarrage de la machine.

La communication avec la base de données a été vérifiée à l'aide d'une commande de test de connexion MongoDB.

3. INSTALLATION ET CONFIGURATION D'OPEN5GS

Open5GS version 2.8.0 a été installé sur Ubuntu à partir de son dépôt logiciel.

Les fonctions réseau principales utilisées sont :
- AMF (Access and Mobility Management Function) : gestion de l'enregistrement et de la mobilité des équipements utilisateurs.
- SMF (Session Management Function) : gestion des sessions PDU.
- UPF (User Plane Function) : traitement du trafic utilisateur.
- AUSF (Authentication Server Function) : gestion de l'authentification.
- UDM (Unified Data Management) : gestion des données des abonnés.
- UDR (Unified Data Repository) : stockage et accès aux données des abonnés.
- NRF (Network Repository Function) : découverte des fonctions réseau.
- NSSF (Network Slice Selection Function) : sélection des tranches réseau.

Les services Open5GS nécessaires ont été démarrés et leur état de fonctionnement a été vérifié avec systemctl.

4. CONFIGURATION DU NETWORK SLICING

L'architecture a été configurée pour prendre en charge deux tranches réseau correspondant à deux catégories de services : eMBB et MIoT.

Les paramètres de slicing utilisés sont les suivants :

- Tranche eMBB :
  - SST : 1
  - DNN : internet
  - Pool IPv4 : 10.45.0.0/16
  - Passerelle UPF : 10.45.0.1

- Tranche MIoT :
  - SST : 3
  - DNN : miot
  - Pool IPv4 : 10.46.0.0/16
  - Passerelle UPF : 10.46.0.1

Les fichiers de configuration concernés sont :
- amf.yaml : configuration de l'AMF et prise en charge des S-NSSAI.
- nssf.yaml : configuration de la sélection et de l'orientation vers les tranches réseau.
- smf.yaml : association des S-NSSAI aux DNN et définition des pools d'adresses IP.
- upf.yaml : configuration de l'UPF et des réseaux utilisateurs.

Le réseau eMBB utilise l'interface ogstun avec l'adresse 10.45.0.1/16.

Le réseau MIoT utilise une seconde interface TUN, ogstun3, avec l'adresse 10.46.0.1/16.

Ces deux interfaces représentent les points de sortie des réseaux utilisateurs au niveau de l'UPF.

5. CONFIGURATION DE L'INTERFACE WEB OPEN5GS

L'interface Open5GS WebUI a été préparée à partir du code source fourni avec Open5GS.

Elle est accessible sur le port 9999 et peut être démarrée avec les commandes suivantes :

cd ~/open5gs-2.8.0/webui
HOSTNAME=0.0.0.0 PORT=9999 npm run dev

L'interface permet notamment :
- De créer et gérer les abonnés.
- De configurer les identifiants IMSI.
- De renseigner les clés d'authentification K et OPc.
- De définir les paramètres AMF.
- D'associer les abonnés aux tranches réseau et aux DNN correspondants.

L'accès à l'interface depuis la machine hôte est effectué à travers la redirection de port VirtualBox, sur le port 9999.

6. CRÉATION ET CONFIGURATION DES ABONNÉS

Deux abonnés ont été créés dans l'interface Open5GS WebUI afin de représenter les deux catégories d'équipements utilisateurs.

Abonné 1 – eMBB :
- IMSI : 999700000000001
- AMF : 8000
- SST : 1
- DNN : internet
- Type de session : IPv4v6
- 5QI : 9
- ARP : 8

Abonné 2 – MIoT :
- IMSI : 999700000000002
- AMF : 8000
- SST : 3
- DNN : miot
- Type de session : IPv4
- 5QI : 9
- ARP : 8

Les paramètres d'authentification ont également été renseignés dans la base de données afin de permettre l'enregistrement des équipements simulés.

7. CONFIGURATION DU RÉSEAU D'ACCÈS AVEC UERANSIM

UERANSIM a été utilisé pour simuler le réseau d'accès 5G et les équipements utilisateurs.

Le fichier gnb.yaml a été configuré avec les paramètres suivants :
- MCC : 999
- MNC : 70
- NCI : 0x000000010
- TAC : 1
- Adresse de liaison du gNodeB : 127.0.0.1
- Adresse NGAP : 127.0.0.1
- Adresse GTP : 127.0.0.1
- Adresse de l'AMF : 127.0.0.5
- Port NGAP : 38412

Les deux S-NSSAI utilisés par les tranches eMBB et MIoT ont été déclarés dans la configuration du gNodeB.

Le gNodeB a été démarré avec la commande :

sudo /opt/UERANSIM/build/nr-gnb -c 5g-network/ueransim/config/gnb.yaml

La procédure d'établissement de la connexion NG avec l'AMF a été réalisée avec succès. Le gNodeB a ainsi pu établir sa connexion avec le cœur de réseau Open5GS.

8. CONFIGURATION ET ENREGISTREMENT DES ÉQUIPEMENTS UTILISATEURS

Deux équipements utilisateurs (UE) ont été configurés avec UERANSIM.

Le premier équipement correspond à la tranche eMBB et utilise le fichier ue-embb.yaml.

Le deuxième équipement correspond à la tranche MIoT et utilise le fichier ue-miot.yaml.

Les équipements ont été lancés avec les commandes suivantes :

sudo /opt/UERANSIM/build/nr-ue -c 5g-network/ueransim/config/ue-embb.yaml

sudo /opt/UERANSIM/build/nr-ue -c 5g-network/ueransim/config/ue-miot.yaml

Les procédures d'enregistrement auprès du réseau 5G ont abouti avec succès pour les deux équipements.

Les deux UE ont également réussi à établir leurs sessions PDU respectives.

9. VÉRIFICATION DE L'ÉTABLISSEMENT DES SESSIONS PDU

Les journaux du SMF ont permis de confirmer l'établissement des deux sessions PDU.

Les informations observées sont les suivantes :

- UE eMBB :
  - SUPI : imsi-999700000000001
  - DNN : internet
  - Adresse IPv4 attribuée : 10.45.0.3

- UE MIoT :
  - SUPI : imsi-999700000000002
  - DNN : miot
  - Adresse IPv4 attribuée : 10.46.0.3

Le nombre de sessions gérées par le SMF est passé à deux.

Les interfaces TUN correspondantes ont également été créées côté UERANSIM :
- uesimtun0 : associée à l'UE eMBB, avec l'adresse 10.45.0.3/24.
- uesimtun1 : associée à l'UE MIoT, avec l'adresse 10.46.0.3/24.

Ces résultats confirment :
- L'enregistrement réussi des deux équipements utilisateurs.
- La prise en charge des deux S-NSSAI configurés.
- L'association de chaque UE à son DNN respectif.
- L'établissement des deux sessions PDU.
- L'attribution d'adresses IPv4 appartenant aux pools configurés pour chaque tranche.

10. ORGANISATION DES FICHIERS DU PROJET ET SAUVEGARDE GITHUB

Les configurations Open5GS ont été copiées dans le dépôt du projet afin de conserver une version documentée et partageable de l'architecture déployée.

Les fichiers ajoutés comprennent :
- 5g-network/open5gs/config/amf.yaml
- 5g-network/open5gs/config/nssf.yaml
- 5g-network/open5gs/config/smf.yaml
- 5g-network/open5gs/config/upf.yaml

Les fichiers d'exemple UERANSIM ont également été préparés :
- 5g-network/ueransim/config/ue-embb.example.yaml
- 5g-network/ueransim/config/ue-miot.example.yaml

Ces fichiers d'exemple utilisent des valeurs fictives pour les paramètres d'authentification. Ils doivent être complétés avec les identifiants réels des abonnés avant toute exécution.

Les configurations UERANSIM contenant les paramètres d'authentification réels ont été conservées séparément dans le répertoire privé de la machine virtuelle.

Une documentation relative à l'installation et au démarrage de la WebUI a été ajoutée :
- docs/open5gs/WEBUI_SETUP.md

Les modifications ont été envoyées sur la branche Git suivante :

feature/partie2-open5gs-core

Le push vers le dépôt GitHub a été effectué avec succès.

11. ÉTAT D'AVANCEMENT ET RÉSULTATS OBTENUS

À ce stade du déploiement, les éléments suivants sont opérationnels et vérifiés :

- Installation d'Open5GS 2.8.0.
- Déploiement de MongoDB 4.4.18 dans Docker.
- Préparation et accès à l'interface Open5GS WebUI.
- Configuration des fonctions principales du cœur 5G.
- Configuration de deux tranches réseau : eMBB et MIoT.
- Association des tranches aux DNN internet et miot.
- Configuration du gNodeB avec UERANSIM.
- Établissement de la connexion NG entre le gNodeB et l'AMF.
- Enregistrement réussi des deux équipements utilisateurs.
- Établissement réussi des deux sessions PDU.
- Attribution d'adresses IPv4 distinctes aux deux équipements.
- Sauvegarde des fichiers de configuration et de la documentation sur GitHub.

Les tests réalisés confirment donc le bon fonctionnement des procédures de contrôle nécessaires à l'enregistrement des UE et à l'établissement de leurs sessions PDU.

La connectivité de bout en bout du plan utilisateur et les tests de circulation du trafic entre les équipements et les réseaux externes restent à traiter dans une prochaine étape.
