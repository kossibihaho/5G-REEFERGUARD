5G-REEFERGUARD
PARTIE 5 – CAS D'USAGE eMBB : TRANSMISSION VIDÉO

1. OBJECTIF

La partie 5 simule la vidéosurveillance du terminal portuaire frigorifique sur le réseau 5G privé.

Les caméras sont représentées par des flux vidéo FFmpeg envoyés à travers l'équipement utilisateur eMBB de UERANSIM, sur la tranche eMBB (SST 1, DNN internet). Le but est de mesurer le débit, les pertes de paquets et les interruptions selon le nombre de flux, puis l'effet de la coexistence avec le trafic MIoT.

Le code se trouve dans le dossier applications/video/ de la branche feature/embb-video.

2. ÉTAT D'AVANCEMENT

À ce stade :
- Le scénario de vidéosurveillance est défini.
- Les scripts de génération, de transmission et de mesure sont écrits.
- Les scripts ont été testés sans le réseau 5G : en local (127.0.0.1), puis avec le récepteur dans un conteneur Docker et un faux UE dans un espace de noms réseau.
- Les scripts ont été adaptés au réseau d'accès de la partie 3 (UE dans des espaces de noms, réseau de données Docker dn-5g).
- Le code a été envoyé sur la branche feature/embb-video et proposé dans une PR en brouillon vers main.

Les essais sur la VM REEFERGUARD-VM01 à travers Open5GS et UERANSIM n'ont pas encore été réalisés. Aucune mesure 5G n'est donc disponible pour l'instant.

3. SCÉNARIO DE VIDÉOSURVEILLANCE

Les flux représentent quatre zones du terminal :
- Stockage : allées de conteneurs frigorifiques.
- Manutention : quai et portique de chargement.
- Circulation : portail d'entrée et circulation des camions.
- Intervention : interventions techniques autour des conteneurs.

Huit caméras ont été définies dans le fichier applications/video/config/cameras.csv :

- cam1 : stockage, 1280x720, 25 images/s, 2 Mbit/s, port 5001
- cam2 : manutention, 1920x1080, 25 images/s, 4 Mbit/s, port 5002
- cam3 : circulation, 1280x720, 25 images/s, 2,5 Mbit/s, port 5003
- cam4 : intervention, 854x480, 15 images/s, 1 Mbit/s, port 5004
- cam5 à cam8 : deuxième série identique (ports 5005 à 5008), pour le scénario à 8 flux

Le débit vidéo cumulé est donc de :
- 2 Mbit/s pour 1 flux.
- 6 Mbit/s pour 2 flux.
- 9,5 Mbit/s pour 4 flux.
- 19 Mbit/s pour 8 flux.

L'encapsulation MPEG-TS ajoute environ 10 % sur le réseau.

Ces débits sont des ordres de grandeur courants pour des caméras IP H.264. Ils ne proviennent pas d'un cahier des charges et peuvent être ajustés.

4. PROFILS VIDÉO ET GÉNÉRATION DES FLUX

Les vidéos de test sont générées avec la mire FFmpeg testsrc2, à laquelle on ajoute du bruit et le nom de la caméra. Cette source est libre de droits et identique à chaque essai, ce qui rend les mesures reproductibles. Une vraie séquence vidéo peut aussi être utilisée.

Paramètres d'encodage :
- Codec : H.264 (libx264), préréglage veryfast, option zerolatency.
- Débit constant (CBR).
- Une image clé toutes les 2 secondes.
- Conteneur : MPEG-TS.
- Transport : UDP, 1316 octets par datagramme (7 paquets MPEG-TS).

Les vidéos sont encodées une seule fois avec le script prepare_videos.sh. Pendant les essais, elles sont envoyées sans ré-encodage. Ainsi, le processeur de la VM n'est pas saturé par plusieurs encodeurs, ce qui permet de distinguer les limites de la VM de celles du réseau simulé.

5. CHEMIN RÉSEAU ET RÉCEPTEUR VIDÉO

Le chemin suit le plan d'adressage de la partie 3 (docs/adressage-routage.md).

Les émetteurs (FFmpeg et le client iPerf3) sont lancés dans l'espace de noms réseau ue-embb, créé par le script ran-start.sh de la partie 3. Dans cet espace de noms, la seule route sort par l'interface uesimtun0 de l'UE eMBB. L'adresse de l'UE (10.45.0.x) change à chaque lancement : les scripts la lisent automatiquement.

Le récepteur vidéo est un conteneur Docker placé sur le réseau de données dn-5g :
- Nom : video-rx
- Adresse : 172.30.0.20 (le courtier MQTT est en 172.30.0.10)
- Image : reeferguard/video-rx (receiver.py et serveur iPerf3), construite avec build_receiver.sh

Le chemin suivi est donc :

ffmpeg (ue-embb) -> uesimtun0 -> UE UERANSIM -> gNodeB -> tunnel GTP-U -> UPF -> ogstun -> réseau dn-5g -> récepteur

C'est aussi à la sortie du pont dn-5g que la partie 3 place le goulot d'étranglement tc de l'essai E4.

Le script check_path.sh vérifie ce chemin en comptant les paquets GTP-U (port UDP 2152) pendant un ping depuis ue-embb. Seul le sens montant (de la caméra vers le réseau) est mesuré, ce qui correspond au trafic d'une caméra.

Le récepteur (receiver.py) reçoit un flux par port UDP et calcule pour chaque caméra :
- Le débit reçu chaque seconde.
- Les pertes estimées à partir des compteurs de continuité MPEG-TS.
- Les interruptions, c'est-à-dire les silences de plus de 500 ms.

Il expose ces mesures pour Prometheus sur le port 8080 (job video de la partie 6).

6. MÉTHODE DE MESURE

Chaque essai comporte deux phases :
- Phase vidéo : les flux FFmpeg sont envoyés vers le récepteur.
- Phase iPerf3 : un flux UDP au même débit cumulé est envoyé, avec des datagrammes de même taille. iPerf3 fournit la mesure de référence des pertes et de la gigue.

La charge processeur et mémoire de la VM est enregistrée pendant les deux phases.

Les scénarios préparés sont :
- s1 : 1 flux vidéo.
- s2 : 2 flux vidéo.
- s4 : 4 flux vidéo.
- s8 : 8 flux vidéo, si la VM le permet.
- coex : 4 flux vidéo en même temps que les agents MIoT de la partie 4.

Chaque scénario est répété 3 fois par défaut. Les paramètres de chaque essai sont enregistrés avec les résultats. Le script summarize.py produit un tableau comparatif.

7. TESTS RÉALISÉS (SANS 5G)

Les scripts ont été testés en mode local, sur 127.0.0.1, sans Open5GS ni UERANSIM. Ces tests valident le fonctionnement des scripts, pas les performances du réseau 5G.

Résultats :
- Les 8 vidéos ont été générées aux débits prévus (par exemple 4,4 Mbit/s mesurés pour cam2, soit 4 Mbit/s de vidéo plus l'encapsulation).
- Le scénario à 4 flux a fonctionné pendant 30 s : 10,2 Mbit/s reçus pour 9,5 Mbit/s de vidéo, aucune perte et aucune interruption, y compris quand les vidéos repartent au début.
- iPerf3 UDP à 10,45 Mbit/s : 0 % de pertes.
- Test de la détection : 2,15 % de datagrammes ont été supprimés volontairement et une coupure de 1,2 s a été ajoutée. Le récepteur a estimé 2,47 % de pertes et a détecté la coupure de 1,2 s.

L'estimation des pertes par le récepteur est donc approximative, ce qui justifie l'utilisation d'iPerf3 comme référence.

Après l'adaptation au réseau de la partie 3, le scénario à 4 flux a été relancé avec le récepteur dans son conteneur Docker sur un réseau dn-5g et un faux UE dans un espace de noms ue-embb (sans UERANSIM) : 10,2 Mbit/s reçus, aucune perte, aucune interruption ; iPerf3 UDP à 10,45 Mbit/s sans perte. Comme prévu, check_path.sh a signalé l'absence de paquets GTP-U, puisque ce faux UE ne passe pas par la 5G.

8. FICHIERS AJOUTÉS

Dans applications/video/ :
- README.md : documentation détaillée et mode d'emploi.
- config/cameras.csv : caméras et profils vidéo.
- config/network.env : paramètres réseau (espace de noms de l'UE, réseau dn-5g, récepteur, ports).
- Dockerfile et scripts/build_receiver.sh : image Docker du récepteur.
- receiver.py : récepteur vidéo et métriques Prometheus.
- scripts/prepare_videos.sh : génération des vidéos de test.
- scripts/check_path.sh : vérification du passage par le tunnel GTP-U.
- scripts/stream.sh : envoi des flux vidéo.
- scripts/iperf_udp.sh : mesure iPerf3 UDP.
- scripts/cpu_monitor.sh : charge de la VM.
- scripts/run_scenario.sh : lancement d'un scénario complet.
- scripts/summarize.py : tableau des résultats.

9. POINTS À VALIDER AVEC L'ÉQUIPE

- Partie 3 : l'adresse 172.30.0.20 du récepteur sur le réseau dn-5g.
- Partie 4 : la commande exacte pour lancer les agents MIoT pendant le scénario coex.
- Partie 6 : le port 8080 et le nom de la cible Prometheus.

10. PROCHAINES ÉTAPES

- Vérifier sur la VM que le trafic de ue-embb passe par la 5G (check_path.sh OK).
- Lancer les scénarios s1, s2 et s4, puis s8 si la VM le permet.
- Lancer le scénario coex avec la partie 4.
- Analyser les résultats et les transmettre à la partie 6 pour les expériences E2, E3 et E4.

11. LIMITES

UERANSIM ne simule ni la propagation radio ni le partage des ressources radio. Les résultats décriront le comportement de la pile logicielle sur la VM, pas celui d'une vraie cellule 5G. Les performances observées ne seront pas attribuées automatiquement au réseau 5G.

L'émetteur, le cœur de réseau et le récepteur partagent le processeur de la même VM.
