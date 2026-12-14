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
| Campagne complète (`s2`, `s4`, `s8`, `coex`) à travers la 5G | ⏳ à faire |

> **Mise à jour du 14/12/2026** : le code, d'abord proposé en PR brouillon sur la branche
> `feature/embb-video`, est fusionné dans `main`. Un premier essai à travers la 5G a été réalisé
> (section 7.3).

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

## 9. Points à valider avec l'équipe

| Avec | Point |
|---|---|
| Partie 3 | L'adresse `172.30.0.20` du récepteur sur `dn-5g` (utilisée avec succès le 14/12) |
| Parties 4 et 6 | L'emplacement du courtier MQTT, et la commande exacte pour lancer les agents MIoT pendant `coex` |
| Partie 6 | Le port 8080 et le nom de la cible Prometheus |

---

## 10. Prochaines étapes

- Lancer les scénarios `s2`, `s4` et `s8` à travers la 5G, avec 3 répétitions chacun.
- Lancer le scénario `coex` avec la partie 4.
- Analyser les résultats et les transmettre à la partie 6 pour les expériences E2, E3 et E4.

---

## 11. Limites

- UERANSIM ne simule ni la propagation radio ni le partage des ressources radio. Les résultats décrivent le
  comportement de la pile logicielle sur la VM, pas celui d'une vraie cellule 5G. Les performances
  observées ne sont pas attribuées automatiquement au réseau 5G.
- L'émetteur, le cœur de réseau et le récepteur partagent le processeur de la même VM.
- Sur un hôte Windows, VirtualBox doit utiliser VT-x : en mode Hyper-V (NEM), la VM se fige sous charge et
  les mesures ne sont pas valables.
