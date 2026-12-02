# PARTIE 3 : Simulation du réseau d'accès 5G avec UERANSIM

## 1. Objectif

Mettre en place la simulation du réseau d'accès radio 5G et des équipements utilisateurs à l'aide d'UERANSIM.

Cette partie doit permettre de connecter des UE simulés au cœur 5G SA développé dans la partie 2.

## 2. Travaux à réaliser

### 2.1. Installation et préparation
- Installer UERANSIM.
- Préparer l'environnement d'exécution du gNodeB et des UE.
- Créer un rôle Ansible (`infrastructure/ansible/roles/ueransim`) : dépendances (cmake, libsctp-dev, lksctp-tools) et compilation d'une version figée d'UERANSIM.
- Identifier les interfaces réseau nécessaires.
- Documenter la configuration retenue.

### 2.2. Configuration du gNodeB
- Configurer le gNodeB simulé.
- Renseigner les paramètres PLMN.
- Configurer les paramètres de connexion au cœur Open5GS.
- Vérifier la cohérence avec la configuration du membre 2.

### 2.3. Configuration des UE
- Préparer les profils des équipements utilisateurs.
- Renseigner les identifiants et paramètres d'authentification.
- Configurer les paramètres nécessaires à l'enregistrement.
- Prévoir plusieurs UE de test.

### 2.4. Connexion au cœur 5G
- Démarrer le gNodeB simulé.
- Démarrer les UE.
- Vérifier leur enregistrement auprès du cœur.
- Vérifier l'établissement des sessions PDU.
- Vérifier l'attribution des adresses IP.
- Tester la connectivité entre les UE et les services accessibles.

### 2.5. Préparation des cas d'usage
- Vérifier que les équipements peuvent accéder aux services nécessaires au trafic MIoT.
- Vérifier que l'environnement permet les essais de transmission vidéo.
- Documenter les limites de la simulation.

### 2.6. Chemin du trafic applicatif
- Faire passer le trafic des applications par l'interface de l'UE (`uesimtun0`), par exemple avec `nr-binder`.
- Vérifier l'accès, depuis l'UE, au broker MQTT et au récepteur vidéo.
- Documenter le chemin complet : UE, tunnel GTP, UPF, réseau de données.

### 2.7. Slices côté accès
- Configurer un UE eMBB (SST 1) et un UE MIoT (SST 3), avec une session PDU par slice.
- Vérifier la slice et l'adresse IP obtenues par chaque session.
- Documenter ce qui est réellement observé (critère CA-05), sans conclure au-delà.

### 2.8. Test d'enregistrement massif d'UE (E0)
- Augmenter progressivement le nombre d'UE UERANSIM enregistrés.
- Relever le maximum atteint sans instabilité, avec le CPU et la RAM consommés.
- Transmettre les résultats à la partie 6 pour l'analyse.

### 2.9. Tâches reprises de la partie 6
- Rédiger le dossier d'adressage et de routage (schéma et tableau) ; la partie 6 valide la jonction avec Minikube.
- Préparer les règles Linux `tc` pour l'essai E4, documentées dans un fichier distinct de la configuration des slices.
- Réaliser les mesures réseau de la campagne (iPerf3, captures tcpdump), à partir de la semaine 4.

## 3. Contraintes techniques

- Utiliser UERANSIM pour le gNodeB et les UE simulés.
- Utiliser la configuration Open5GS fournie par le membre 2.
- Maintenir une cohérence des identifiants et paramètres réseau.
- Distinguer le nombre d'UE enregistrés du nombre d'agents applicatifs simulant les capteurs.
- Ne pas présenter la simulation comme un déploiement radio physique réel.
- Documenter séparément la configuration des slices et les règles `tc` ; ne pas confondre ces deux mécanismes.

## 4. Livrables attendus

- gNodeB simulé opérationnel.
- Profils UE configurés.
- Connexion avec Open5GS vérifiée.
- Tests d'enregistrement et de sessions PDU.
- Tests de connectivité.
- Schéma et documentation de l'architecture d'accès 5G.
- Dossier d'adressage et de routage.
- Résultats du test d'enregistrement massif (E0).
- Règles `tc` documentées pour E4.
- Rôle Ansible d'installation d'UERANSIM.

## 5. Critères de validation

- Le gNodeB communique avec le cœur 5G.
- Les UE peuvent s'enregistrer.
- Les sessions PDU sont établies.
- Les équipements obtiennent une connectivité vérifiée.
- Les informations nécessaires aux personnes chargées de faire les parties 4 et 5 sont disponibles.
- Le trafic d'une application peut être transmis par l'interface de l'UE.
- Le nombre maximal d'UE enregistrés est mesuré et documenté.
