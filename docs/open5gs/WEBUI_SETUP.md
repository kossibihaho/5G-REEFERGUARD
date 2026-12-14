# Open5GS WebUI - Installation et lancement

## Version utilisée
Open5GS WebUI issue du projet officiel Open5GS.
Version du cœur utilisée : 2.8.0.

## Emplacement utilisé sur la VM
~/open5gs-2.8.0/webui

## Installation des dépendances
cd ~/open5gs-2.8.0/webui
npm install

## Démarrage de l'interface
HOSTNAME=0.0.0.0 PORT=9999 npm run dev

## Accès
http://127.0.0.1:9999

Pour un accès depuis Windows, configurer la redirection
du port 9999 dans VirtualBox.

## Sécurité
Ne jamais versionner le fichier .env.
Ne jamais publier SECRET_KEY ou JWT_SECRET_KEY.
Ne pas publier les mots de passe des comptes WebUI.
Les abonnés eMBB et MIoT sont stockés dans MongoDB.
