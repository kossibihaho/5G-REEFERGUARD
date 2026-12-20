# Partie 5 : cas d'usage eMBB, transmission vidéo

## 1. Objectif

La partie 5 simule la vidéosurveillance du terminal portuaire frigorifique sur le réseau 5G privé.

Les caméras sont représentées par des flux vidéo FFmpeg envoyés à travers l'UE eMBB de UERANSIM, sur la
tranche eMBB (SST 1, DNN `internet`). Le but est de mesurer le débit, les pertes de paquets et les
interruptions selon le nombre de flux, puis l'effet de la coexistence avec le trafic MIoT.

Le code se trouve dans `applications/video/`.

---

## 2. État d'avancement

| Étape | État |
|---|---|
| Scénario de vidéosurveillance défini | ✅ |
| Scripts de génération, de transmission et de mesure écrits | ✅ |
| Tests sans 5G (local, puis récepteur Docker et faux UE dans un espace de noms) | ✅ |
| Adaptation au réseau d'accès de la partie 3 (UE en espaces de noms, réseau `dn-5g`) | ✅ |
| Code intégré dans `main` | ✅ |
| Premier essai à travers Open5GS et UERANSIM (scénario `s1`) | ✅ le 14/12 |
| Campagne complète (`s1`, `s2`, `s4`, `s8`, `coex`, 3 répétitions) à travers la 5G | ✅ les 15 et 16/12 (section 12) |
| Taux de livraison MIoT pendant `coex` | ✅ 100 % (6 500/6 500 messages, délai moyen 5,8 s, essai E3 du 19/12, `experiments/results/resultats_E3.csv`) |

---

## 3. Scénario de vidéosurveillance

Les flux représentent quatre zones du terminal :

| Zone | Ce qui est filmé |
|---|---|
| Stockage | Allées de conteneurs frigorifiques |
| Manutention | Quai et portique de chargement |
| Circulation | Portail d'entrée et circulation des camions |
| Intervention | Interventions techniques autour des conteneurs |

Huit caméras sont définies dans `applications/video/config/cameras.csv` :

| Caméra | Zone | Résolution | Images/s | Débit | Port |
|---|---|---|---|---|---|
| cam1 | Stockage | 1280x720 | 25 | 2 Mbit/s | 5001 |
| cam2 | Manutention | 1920x1080 | 25 | 4 Mbit/s | 5002 |
| cam3 | Circulation | 1280x720 | 25 | 2,5 Mbit/s | 5003 |
| cam4 | Intervention | 854x480 | 15 | 1 Mbit/s | 5004 |
| cam5 à cam8 | Deuxième série identique | | | | 5005 à 5008 |

Débit vidéo cumulé :

| Scénario | Flux | Débit vidéo |
|---|---|---|
| `s1` | 1 | 2 Mbit/s |
| `s2` | 2 | 6 Mbit/s |
| `s4` | 4 | 9,5 Mbit/s |
| `s8` | 8 | 19 Mbit/s |

L'encapsulation MPEG-TS ajoute environ 10 % sur le réseau. Ces débits sont des ordres de grandeur courants
pour des caméras IP H.264 : ils ne viennent pas du cahier des charges et peuvent être ajustés.

---

## 4. Profils vidéo et génération des flux

Les vidéos de test sont générées avec la mire FFmpeg `testsrc2`, à laquelle on ajoute du bruit et le nom
de la caméra. Cette source est libre de droits et identique à chaque essai, ce qui rend les mesures
reproductibles. Une vraie séquence vidéo peut aussi être utilisée.

| Paramètre | Valeur |
|---|---|
| Codec | H.264 (libx264), préréglage `veryfast`, option `zerolatency` |
| Débit | Constant (CBR) |
| Image clé | Toutes les 2 secondes |
| Conteneur | MPEG-TS |
| Transport | UDP, 1316 octets par datagramme (7 paquets MPEG-TS) |

Les vidéos sont encodées une seule fois avec `prepare_videos.sh`, puis envoyées sans ré-encodage pendant les
essais. Le processeur de la VM n'est donc pas saturé par plusieurs encodeurs, ce qui permet de distinguer
les limites de la VM de celles du réseau simulé.

---

## 5. Chemin réseau et récepteur vidéo

Le chemin suit le plan d'adressage de la partie 3 (`docs/adressage-routage.md`).

Les émetteurs (FFmpeg et le client iPerf3) sont lancés dans l'espace de noms `ue-embb`, créé par
`ran-start.sh` (partie 3). Dans cet espace de noms, la seule route sort par `uesimtun0`. L'adresse de l'UE
(`10.45.0.x`) change à chaque lancement : les scripts la lisent automatiquement.

Le récepteur est un conteneur Docker sur le réseau de données `dn-5g` :

| Élément | Valeur |
|---|---|
| Nom | `video-rx` |
| Adresse | `172.30.0.20` (le courtier MQTT est prévu en `172.30.0.10`) |
| Image | `reeferguard/video-rx` (`receiver.py` et serveur iPerf3), construite avec `build_receiver.sh` |

Chemin suivi :

```
ffmpeg (ue-embb) → uesimtun0 → UE UERANSIM → gNodeB → tunnel GTP-U → UPF → ogstun → réseau dn-5g → récepteur
```

C'est aussi à la sortie du pont `dn-5g` que la partie 3 place le goulot `tc` de l'essai E4.

`check_path.sh` vérifie ce chemin en comptant les paquets GTP-U (port UDP 2152) pendant un ping depuis
`ue-embb`. Seul le sens montant (caméra vers réseau) est mesuré, ce qui correspond au trafic d'une caméra.

Pour chaque caméra, le récepteur (`receiver.py`) reçoit un flux par port UDP et calcule :

- le débit reçu chaque seconde ;
- les pertes estimées à partir des compteurs de continuité MPEG-TS ;
- les interruptions, c'est-à-dire les silences de plus de 500 ms.

Il expose ces mesures pour Prometheus sur le port 8080 (job `video` de la partie 6).

---

## 6. Méthode de mesure

Chaque essai comporte deux phases :

1. **Phase vidéo** : les flux FFmpeg sont envoyés vers le récepteur.
2. **Phase iPerf3** : un flux UDP au même débit cumulé, avec des datagrammes de même taille. iPerf3 fournit
   la mesure de référence des pertes et de la gigue.

La charge processeur et mémoire de la VM est enregistrée pendant les deux phases.

| Scénario | Contenu |
|---|---|
| `s1` | 1 flux vidéo |
| `s2` | 2 flux vidéo |
| `s4` | 4 flux vidéo |
| `s8` | 8 flux vidéo |
| `coex` | 4 flux vidéo en même temps que les agents MIoT de la partie 4 |

Chaque scénario est répété 3 fois par défaut. Les paramètres de chaque essai sont enregistrés avec les
résultats, et `summarize.py` produit un tableau comparatif.

---

## 7. Tests réalisés

### 7.1 En local, sans 5G

Ces tests, faits sur `127.0.0.1` sans Open5GS ni UERANSIM, valident les scripts, pas les performances du
réseau 5G.

- Les 8 vidéos ont été générées aux débits prévus (par exemple 4,4 Mbit/s mesurés pour cam2, soit 4 Mbit/s
  de vidéo plus l'encapsulation).
- Scénario à 4 flux pendant 30 s : 10,2 Mbit/s reçus pour 9,5 Mbit/s de vidéo, aucune perte et aucune
  interruption, y compris quand les vidéos repartent au début.
- iPerf3 UDP à 10,45 Mbit/s : 0 % de pertes.
- Test de la détection : 2,15 % de datagrammes ont été supprimés volontairement et une coupure de 1,2 s a été
  ajoutée. Le récepteur a estimé 2,47 % de pertes et a détecté la coupure.

L'estimation des pertes par le récepteur est donc approximative, ce qui justifie l'utilisation d'iPerf3
comme référence.

### 7.2 Avec le récepteur Docker et un faux UE, sans UERANSIM

Scénario à 4 flux, récepteur dans son conteneur sur `dn-5g`, faux UE dans l'espace de noms `ue-embb` :
10,2 Mbit/s reçus, aucune perte, aucune interruption. iPerf3 UDP à 10,45 Mbit/s sans perte. Comme prévu,
`check_path.sh` a signalé l'absence de paquets GTP-U, puisque ce faux UE ne passe pas par la 5G.

### 7.3 À travers Open5GS et UERANSIM (14/12/2026)

> **Mise à jour du 14/12** : premier essai sur la VM `REEFERGUARD-VM01`, à travers le cœur 5G et le RAN
> simulé (VirtualBox en VT-x).

`check_path.sh` : **OK, 20 paquets GTP-U** vus pendant 10 pings. Le trafic de `ue-embb` traverse bien le
gNodeB et l'UPF.

Scénario `s1` (1 flux, 20 s, 1 répétition) :

| Mesure | Résultat |
|---|---|
| Débit vidéo reçu | 2 165,8 kbit/s pour 2 000 kbit/s de vidéo (encapsulation MPEG-TS comprise) |
| Pertes estimées (MPEG-TS) | 0 % |
| Interruptions | 0 (silence maximal de 137 ms) |
| iPerf3 UDP à 2,2 Mbit/s | 0 perte sur 4 180 paquets, gigue de 0,15 ms |
| CPU de la VM (moyen / max) | 4,8 % / 9 % |

> **Correction de `check_path.sh` (14/12)** : le script s'arrêtait sans message. Le profil AppArmor de
> `tcpdump` refuse les fichiers de capture sans extension `.pcap`, et `fs.protected_regular` empêche root
> d'écrire dans un fichier de `/tmp` appartenant à un autre utilisateur. Le fichier de capture est
> maintenant créé par root avec l'extension `.pcap`, et un échec de lecture affiche « ÉCHEC » au lieu de
> quitter en silence.

> **Capacité du RAN** : la partie 3 a mesuré 30 Mbit/s sans perte ni coupure à travers le RAN simulé
> (`experiments/validation/capacite_ran_vtx/`). Tous les scénarios, y compris `s8` (19 Mbit/s), sont
> donc réalisables sur ce banc.

---

## 8. Fichiers

Dans `applications/video/` :

| Fichier | Rôle |
|---|---|
| `README.md` | Documentation détaillée et mode d'emploi |
| `config/cameras.csv` | Caméras et profils vidéo |
| `config/network.env` | Paramètres réseau (espace de noms de l'UE, réseau `dn-5g`, récepteur, ports) |
| `Dockerfile`, `scripts/build_receiver.sh` | Image Docker du récepteur |
| `receiver.py` | Récepteur vidéo et métriques Prometheus |
| `scripts/prepare_videos.sh` | Génération des vidéos de test |
| `scripts/check_path.sh` | Vérification du passage par le tunnel GTP-U |
| `scripts/stream.sh` | Envoi des flux vidéo |
| `scripts/iperf_udp.sh` | Mesure iPerf3 UDP |
| `scripts/cpu_monitor.sh` | Charge de la VM |
| `scripts/run_scenario.sh` | Lancement d'un scénario complet |
| `scripts/summarize.py` | Tableau des résultats |

---

## 9. Points validés avec l’équipe

| Avec | Point |
|---|---|
| Partie 3 | Récepteur en `172.30.0.20` sur `dn-5g` |
| Parties 4 et 6 | Courtier MQTT en `172.30.0.10` sur `dn-5g`, agents lancés avec `run_agents.sh` dans l’UE MIoT (ou eMBB pour la configuration A de E4) |
| Partie 6 | Port 8080, cible Prometheus `video` (`host.minikube.internal:8080`) |

---

## 10. Suites données

- ~~Lancer `s2`, `s4`, `s8` et `coex` à travers la 5G, 3 répétitions chacun~~ : fait, voir la section 12.
- Taux de livraison et délai MIoT pendant la coexistence : faits dans l’essai E3 de la campagne finale (19/12).
- Capacité du lien au-delà de 8 flux : mesurée par B0 (sans perte notable jusqu’à 60 Mbit/s).
- E2 à E4 rejoués sur la VM de référence le 19/12 (`experiments/results/analyse_resultats.md`).

---

## 11. Limites

- UERANSIM ne simule ni la propagation radio ni le partage des ressources radio. Les résultats décrivent le
  comportement de la pile logicielle sur la VM, pas celui d'une vraie cellule 5G. Les performances
  observées ne sont pas attribuées automatiquement au réseau 5G.
- L'émetteur, le cœur de réseau et le récepteur partagent le processeur de la même VM.
- Sur un hôte Windows, VirtualBox doit utiliser VT-x : en mode Hyper-V (NEM), la VM se fige sous charge et
  les mesures ne sont pas valables.

---

## 12. Résultats et analyse (campagne du 15-16/12/2026)

### 12.1 Conditions des essais

| Paramètre | Valeur |
|---|---|
| Machine | VM `ubuntu2` (VirtualBox), Ubuntu 26.04, 4 vCPU |
| Chaîne 5G | Open5GS 2.8.0 + UERANSIM v3.2.7, UE eMBB dans l'espace de noms `ue-embb` (SST 1, DNN `internet`) |
| Récepteur | conteneur `video-rx` (172.30.0.20) sur le réseau de données `dn-5g` |
| Chemin vérifié | `check_path.sh` : paquets GTP-U vus, le trafic traverse bien gNodeB → UPF |
| Durée | 60 s par phase (vidéo, puis iPerf3 UDP), 3 répétitions par scénario |
| Vidéos | préparées une seule fois (H.264 CBR, MPEG-TS, 1316 octets par datagramme), envoyées sans ré-encodage |
| iPerf3 UDP | même débit cumulé que la vidéo + 10 %, datagrammes de 1316 octets |
| Scénario `coex` | 4 flux vidéo (comme `s4`) + 20 agents MIoT dans `ue-miot` (`run_agents.sh 20 1 60` : 1 message/s par agent pendant 60 s), courtier Mosquitto joint en 10.46.0.1 |

Dossiers de résultats (sur la VM) : `applications/video/results/20261215_234015_s1`, `…_234656_s2`,
`…_235338_s4`, `20261216_000018_s8`, `20261216_002521_coex`.

### 12.2 Tableau des résultats (moyennes sur 3 répétitions)

| Scénario | Flux | Débit cible (kbit/s) | Débit reçu (kbit/s) | Pertes TS estimées (%) | Interruptions | Silence max (ms) | iPerf3 (Mbit/s) | Pertes iPerf3 (%) | Gigue iPerf3 (ms) | CPU moyen vidéo (%) | CPU max vidéo (%) | CPU moyen iPerf3 (%) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `s1` | 1 | 2 000 | 2 118,7 | 0 | 0 | 129,0 (max 156,3) | 2,2 | 0 | 0,099 | 3,4 | 22,3 | 5,2 |
| `s2` | 2 | 6 000 | 6 300,0 | 0,008 | 0 | 93,7 (max 111,4) | 6,6 | 0 | 0,176 | 6,6 | 39,0 | 10,5 |
| `s4` | 4 | 9 500 | 10 009,8 | 0,002 | 0 | 103,3 (max 117,0) | 10,45 | 0,001 | 0,113 | 9,7 | 63,0 | 13,7 |
| `s8` | 8 | 19 000 | 20 006,2 | 0,005 | 0 | 92,2 (max 97,5) | 20,9 | 0,075 | 0,059 | 11,1 | 44,7 | 13,6 |
| `coex` | 4 + MIoT | 9 500 | 10 007,8 | 0,004 | 0 | 111,1 (max 117,0) | 10,45 | 0,002 | 0,164 | 7,4 | 35,3 | 13,5 |

« Silence max » : moyenne des 3 répétitions du plus long silence observé sur un flux, et entre parenthèses
la plus grande valeur. Une interruption est comptée au-delà de 500 ms de silence.

Détail par répétition (valeurs brutes de `summary.csv`) :

| Scénario | Rép. | Débit reçu (kbit/s) | Pertes TS (%) | Silence max (ms) | Pertes iPerf3 (%) | Gigue (ms) | CPU moy / max vidéo (%) |
|---|---|---|---|---|---|---|---|
| `s1` | 1 / 2 / 3 | 2 118,7 / 2 118,7 / 2 118,8 | 0 / 0 / 0 | 156,3 / 106,7 / 123,9 | 0 / 0 / 0 | 0,111 / 0,116 / 0,069 | 3,5-20 / 3,6-22 / 3,0-25 |
| `s2` | 1 / 2 / 3 | 6 298,2 / 6 303,4 / 6 298,5 | 0,008 / 0 / 0,016 | 82,8 / 87,0 / 111,4 | 0 / 0 / 0 | 0,110 / 0,128 / 0,289 | 8,7-77 / 6,2-21 / 4,9-19 |
| `s4` | 1 / 2 / 3 | 10 008,3 / 10 009,7 / 10 011,3 | 0,004 / 0,001 / 0,002 | 97,7 / 95,1 / 117,0 | 0 / 0,003 / 0 | 0,127 / 0,081 / 0,132 | 10,0-82 / 8,2-27 / 11,0-80 |
| `s8` | 1 / 2 / 3 | 19 986,2 / 20 023,0 / 20 009,5 | 0,006 / 0,005 / 0,004 | 85,0 / 97,5 / 94,0 | 0,040 / 0,145 / 0,039 | 0,033 / 0,119 / 0,024 | 10,9-46 / 11,2-43 / 11,1-45 |
| `coex` | 1 / 2 / 3 | 10 012,4 / 10 002,2 / 10 008,7 | 0,003 / 0,003 / 0,007 | 112,3 / 104,1 / 117,0 | 0 / 0 / 0,005 | 0,184 / 0,134 / 0,174 | 8,4-34 / 6,0-35 / 7,7-37 |

### 12.3 Montée en charge de `s1` à `s8` (expérience E2)

- **Débit** : le débit reçu suit exactement la charge, de 2,1 à 20,0 Mbit/s. Il dépasse le débit vidéo
  cible de 5 à 6 % dans tous les scénarios, ce qui correspond à l'encapsulation MPEG-TS (l'estimation de
  10 % faite au départ était trop haute). Les 3 répétitions sont très proches (écart-type de 0,1 à
  19 kbit/s), donc les mesures sont reproductibles.
- **Pertes** : les pertes estimées par le récepteur restent sous 0,02 % dans tous les essais. iPerf3, qui
  sert de référence, ne mesure aucune perte jusqu'à `s2` et seulement 0,003 % sur une répétition de `s4`.
  À `s8` (20,9 Mbit/s), des pertes apparaissent sur les 3 répétitions : 0,04 à 0,145 %, soit 0,075 % en
  moyenne (de l'ordre d'une centaine de datagrammes sur environ 119 000). Elles restent très faibles, mais
  c'est le premier palier où elles sont systématiques.
- **Continuité** : aucune interruption (silence > 500 ms) dans aucun essai. Le plus long silence observé
  est de 156 ms, en `s1`, ce qui reste bien en dessous du seuil.
- **Gigue** : entre 0,02 et 0,29 ms, sans tendance liée au nombre de flux.
- **Processeur** : la charge moyenne de la VM passe de 3,4 % (`s1`) à 11,1 % (`s8`). La VM n'est donc pas
  saturée : les pertes de `s8` ne viennent pas d'un manque de CPU. Les pics de 77 à 82 % en `s2` et `s4`
  sont isolés (moyenne sous 11 % sur la même répétition) et absents de `s8`. Ce sont probablement des pics
  au démarrage des processus, sans lien avec la charge réseau (hypothèse non vérifiée).

### 12.4 Coexistence avec le MIoT : `coex` contre `s4` (expérience E3)

| Mesure | `s4` (vidéo seule) | `coex` (vidéo + MIoT) | Écart |
|---|---|---|---|
| Débit reçu (kbit/s) | 10 009,8 | 10 007,8 | -0,02 % |
| Pertes TS estimées (%) | 0,002 | 0,004 | négligeable |
| Interruptions | 0 | 0 | aucun |
| Silence max moyen (ms) | 103,3 | 111,1 | +8 ms |
| Pertes iPerf3 (%) | 0,001 | 0,002 | négligeable |
| Gigue iPerf3 (ms) | 0,113 | 0,164 | +0,05 ms |
| CPU moyen vidéo (%) | 9,7 | 7,4 | dans la variation normale |

Avec 20 agents MIoT, **aucun effet mesurable** du trafic MIoT sur les flux vidéo : le débit, les pertes
et la continuité sont identiques à `s4`, aux variations d'une répétition à l'autre près. La gigue est
légèrement plus haute (+0,05 ms), mais l'écart est du même ordre que la variation entre répétitions de
`s4` (0,081 à 0,132 ms). On ne peut donc pas l'attribuer au MIoT.

Ce résultat s'explique par la charge MIoT : 20 agents à 1 message par seconde représentent quelques
dizaines de kbit/s, moins de 1 % du débit vidéo. Il ne montre pas que les slices protègent la vidéo, car
les deux slices ont la même priorité (voir les limites).

L'effet inverse (de la vidéo sur la livraison des messages MIoT) n'est pas mesuré dans ce tableau. Il faut
le compléter avec le taux de livraison de la partie 4 (`calcul_taux.py` ou `repN/miot.log`).

### 12.5 Limites

- **Une seule VM** : émetteurs, gNodeB, UE, cœur 5G, récepteur et courtier MQTT partagent les mêmes
  4 vCPU. UERANSIM ne simule ni la propagation radio ni le partage des ressources radio. Les résultats
  décrivent donc la pile logicielle sur la VM, pas une vraie cellule 5G, et ne doivent pas être attribués
  automatiquement aux performances de la 5G.
- **Ubuntu 26.04 au lieu de 24.04** : la VM de référence de l'équipe est en 24.04. Les essais ont été
  faits sur une VM personnelle en 26.04, avec un paquet Open5GS différent (`2.8.0~resolute6`) et UERANSIM
  recompilé (voir la section 13). La version du cœur et du RAN est la même, mais les résultats sont à
  confirmer sur `REEFERGUARD-VM01`.
- **Capacité du RAN** : la partie 3 a mesuré 30 Mbit/s sans perte à travers le RAN simulé
  (`experiments/validation/capacite_ran_vtx/`, sur la VM de référence). `s8`, à 20 Mbit/s, reste en dessous
  de cette limite. Les petites pertes vues à `s8` montrent qu'on s'en approche sur cette VM, mais le point
  de saturation n'a pas été mesuré ici (pas de scénario au-delà de 8 flux).
- **5QI identiques** : les deux abonnés ont le même profil QoS (5QI 9, ARP 8). Les slices SST 1 et SST 3
  séparent logiquement le trafic, sans réserver de ressources ni donner de priorité. La différenciation
  réelle sera testée dans E4 avec les règles `tc` de la partie 3.
- **Scénario `coex`** :
  - Avec `run_agents.sh 20 1 60`, les agents envoient pendant 60 s. Ils couvrent donc la phase vidéo, mais
    pas, ou très peu, la phase iPerf3 qui suit. Les mesures iPerf3 de `coex` sont donc presque sans MIoT.
  - Les agents publient vers 10.46.0.1 (interface `ogstun2` de l'UPF), et non vers un courtier sur `dn-5g`
    (172.30.0.10 dans le plan d'adressage). Le trafic MIoT traverse bien la 5G, mais pas le pont `dn-5g`
    où se trouve le goulot `tc` de E4.
  - Mosquitto a été ouvert sans authentification (`allow_anonymous true`) pour cet essai.
  - Une seule charge MIoT (20 agents) a été testée.
- **Pertes estimées par le récepteur** : calculées à partir des compteurs de continuité MPEG-TS, elles sont
  approximatives (voir 7.1). iPerf3 reste la référence pour les pertes.

### 12.6 Conclusion

Sur ce banc, le réseau 5G simulé transporte jusqu'à 8 flux de vidéosurveillance (20 Mbit/s) sans
interruption, avec des pertes très faibles et une gigue inférieure à 0,3 ms. La VM reste loin de la
saturation (CPU moyen de 11 % au maximum). Les premières pertes systématiques, encore très faibles
(0,075 % en moyenne), apparaissent à 8 flux. Avec 20 agents MIoT en parallèle, aucun effet du MIoT sur la
vidéo n'est mesurable. Les prochaines étapes sont :

1. compléter `coex` avec le taux de livraison MIoT ;
2. tester une charge MIoT plus forte, qui couvre aussi la phase iPerf3 ;
3. ajouter un palier au-delà de 8 flux pour trouver la limite ;
4. rejouer les essais sur la VM de référence pour E4 (trafic partagé, slices et `tc`).

---

## 13. Difficultés rencontrées

La campagne a été réalisée sur une VM personnelle en **Ubuntu 26.04**, alors que les playbooks du dépôt
visent la 24.04. Plusieurs adaptations ont été nécessaires :

| Problème | Adaptation |
|---|---|
| Le paquet Open5GS figé (`2.8.0~noble5`) n'existe que pour la 24.04 | `open5gs_version=2.8.0~resolute6` |
| L'ajout du PPA Open5GS échouait (clé du serveur de clés inaccessible) | PPA et clé ajoutés à la main |
| `mongosh` absent des dépôts MongoDB pour la 26.04 | installé depuis le dépôt MongoDB de la 24.04 (`noble`) |
| UERANSIM v3.2.7 ne compilait pas avec le compilateur récent (types `uint*_t` non déclarés) | compilation avec `CXXFLAGS="-include cstdint"` |
| `/etc/iproute2/rt_tables` absent (déplacé dans `/usr/share/iproute2` sur 26.04) | fichier copié dans `/etc/iproute2` |
| Mémoire insuffisante pendant l'installation et la compilation | ajout d'un fichier d'échange (swap) |
| Mosquitto n'écoute que sur localhost par défaut : les agents de `ue-miot` ne pouvaient pas le joindre | configuration `listener 1883 0.0.0.0` et `allow_anonymous true`, agents dirigés vers 10.46.0.1 |

Ces adaptations ne sont pas dans le dépôt. Pour qu'un autre membre puisse refaire les essais en 26.04, il
faudrait les ajouter aux rôles Ansible (choix de la version selon la version d'Ubuntu, option de
compilation d'UERANSIM). Pour Mosquitto, il faut aussi décider avec la partie 4 d'une configuration
définitive, avec authentification.
