# PARTIE 3 : Simulation du réseau d'accès 5G avec UERANSIM

## 1. Objectif

Mettre en place la simulation du réseau d'accès radio 5G et des équipements utilisateurs à l'aide d'UERANSIM.

Cette partie doit permettre de connecter des UE simulés au cœur 5G SA développé dans la partie 2.

## 2. Travaux à réaliser

### 2.1. Installation et préparation
- Installer UERANSIM.
- Préparer l'environnement d'exécution du gNodeB et des UE.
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

## 3. Contraintes techniques

- Utiliser UERANSIM pour le gNodeB et les UE simulés.
- Utiliser la configuration Open5GS fournie par le membre 2.
- Maintenir une cohérence des identifiants et paramètres réseau.
- Distinguer le nombre d'UE enregistrés du nombre d'agents applicatifs simulant les capteurs.
- Ne pas présenter la simulation comme un déploiement radio physique réel.

## 4. Livrables attendus

- gNodeB simulé opérationnel.
- Profils UE configurés.
- Connexion avec Open5GS vérifiée.
- Tests d'enregistrement et de sessions PDU.
- Tests de connectivité.
- Schéma et documentation de l'architecture d'accès 5G.

## 5. Critères de validation

- Le gNodeB communique avec le cœur 5G.
- Les UE peuvent s'enregistrer.
- Les sessions PDU sont établies.
- Les équipements obtiennent une connectivité vérifiée.
- Les informations nécessaires aux personnes chargées de faire les parties 4 et 5 sont disponibles.
