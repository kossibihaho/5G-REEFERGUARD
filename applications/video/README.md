# Partie 5 : cas d'usage eMBB, vidéosurveillance du terminal

> Statut : scripts testés sans 5G (en local, puis avec le récepteur Docker et un faux UE), puis **à travers Open5GS + UERANSIM**
> sur la VM : premier essai `s1` le 14/12, campagne complète les 15 et 16/12 (`docs/hamza.md`, section 12).
> Les résultats des essais E2 à E4 sont dans [`experiments/results/`](../../experiments/results/).

Ce dossier simule les caméras de surveillance du terminal portuaire frigorifique.
Les caméras sont des terminaux eMBB : elles envoient leur vidéo **vers le réseau**
(sens montant) à travers l'UE UERANSIM `ue-embb` (slice SST 1, DNN `internet`).
Le chemin réseau suit le plan de la partie 3 (`docs/adressage-routage.md`).

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `config/cameras.csv` | Les 8 caméras : zone, résolution, images/s, débit cible, codec, port UDP. |
| `config/network.env` | Paramètres réseau (espace de noms de l'UE, réseau `dn-5g`, récepteur, ports). Surchargeables par variable d'environnement. |
| `Dockerfile`, `scripts/build_receiver.sh` | Image du récepteur (`receiver.py` + serveur iPerf3). |
| `scripts/prepare_videos.sh` | Encode une fois les vidéos de test (H.264 à débit constant, MPEG-TS). |
| `scripts/check_path.sh` | Vérifie que le trafic passe bien par le tunnel GTP-U (sinon les mesures ne valent rien). |
| `receiver.py` | Récepteur vidéo : débit, pertes estimées, interruptions, `/metrics` Prometheus. |
| `scripts/stream.sh` | Lance N flux FFmpeg depuis l'UE eMBB. |
| `scripts/iperf_udp.sh` | Mesure de référence des pertes et de la gigue (iPerf3 UDP). |
| `scripts/cpu_monitor.sh` | Charge CPU/mémoire de la VM pendant l'essai. |
| `scripts/run_scenario.sh` | Lance un scénario complet (s1, s2, s4, s8, coex) avec répétitions. |
| `scripts/summarize.py` | Tableaux de résultats (CSV + Markdown pour le rapport). |

## 2. Scénario de vidéosurveillance

| Caméra | Zone | Ce qui est filmé | Résolution | i/s | Débit cible | Codec | Port |
|---|---|---|---|---|---|---|---|
| cam1 | stockage | Allées de conteneurs frigorifiques | 1280x720 | 25 | 2,0 Mbit/s | H.264 | 5001 |
| cam2 | manutention | Quai et portique de chargement | 1920x1080 | 25 | 4,0 Mbit/s | H.264 | 5002 |
| cam3 | circulation | Portail d'entrée, camions | 1280x720 | 25 | 2,5 Mbit/s | H.264 | 5003 |
| cam4 | intervention | Interventions autour des conteneurs | 854x480 | 15 | 1,0 Mbit/s | H.264 | 5004 |
| cam5 à cam8 | idem | Deuxième série (scénario 8 flux) | idem | | idem | | 5005-5008 |

Débit vidéo cumulé : **1 flux = 2 Mbit/s, 2 flux = 6 Mbit/s, 4 flux = 9,5 Mbit/s, 8 flux = 19 Mbit/s**.
Sur le réseau, l'encapsulation MPEG-TS ajoute environ 10 % (`muxrate`).

**Vidéos de test.** Par défaut : la mire FFmpeg `testsrc2` avec du bruit et le nom de la
caméra incrusté. Elle est libre de droits et identique à chaque essai. On peut utiliser une
vraie séquence : `./prepare_videos.sh 60 ma_video.mp4`.

**Encodage.** H.264 (libx264, `veryfast`, `zerolatency`), débit constant (CBR, `nal-hrd=cbr`),
une image clé toutes les 2 s. Les vidéos sont encodées **une seule fois** puis envoyées sans
ré-encodage (`-c copy`) : la VM n'est pas saturée par les encodeurs, ce qui permet de
distinguer les limites de la VM de celles du réseau. `LIVE=1` force l'encodage en direct.

## 3. Chemin réseau

```
 VM reeferguard-vm01
   espace de noms ue-embb                     réseau Docker dn-5g (172.30.0.0/24)
   ffmpeg / iperf3 -c                         conteneur video-rx 172.30.0.20
        │ route par défaut                    receiver.py (UDP 5001-5008, :8080)
        ▼                                     iperf3 -s (5201)
   uesimtun0 10.45.0.x                               ▲
        │ nr-ue ── br-ran ── nr-gnb                   │ routage du noyau
        ▼                                             │
        ══ GTP-U (UDP 2152) ══► UPF ─► ogstun 10.45.0.1
```

- Les émetteurs (FFmpeg, client iPerf3) tournent dans l'espace de noms `ue-embb` créé par
  la partie 3 (`ran-start.sh`) : leur seule route sort par `uesimtun0`, donc par la 5G.
- Le récepteur est un conteneur sur le réseau de données `dn-5g`, à côté du courtier MQTT.
  C'est aussi là que la partie 3 place le goulot `tc` de l'essai E4 (sortie du pont `dn-5g`).
- L'adresse de l'UE (10.45.0.x) change à chaque lancement : les scripts la lisent dans
  l'espace de noms, elle n'est jamais codée en dur.
- `check_path.sh` compte les paquets GTP-U pendant un ping : sans eux, le trafic contourne la 5G.

Seul le **sens montant** (caméra vers réseau) est mesuré, ce qui correspond au trafic d'une caméra.

## 4. Mode d'emploi

Prérequis : Open5GS démarré (partie 2), RAN démarré avec
`sudo 5g-network/ueransim/ran-start.sh start` (partie 3), réseau Docker `dn-5g` créé par
`ran.yml`. FFmpeg, iPerf3 et tcpdump sont installés par Ansible (`site.yml`).

```bash
cd applications/video/scripts
./prepare_videos.sh 60                 # une seule fois
./build_receiver.sh                    # une seule fois (image Docker du récepteur)
sudo -v                                # les émetteurs tournent dans l'espace de noms (sudo)
./check_path.sh                        # doit afficher "OK"

./run_scenario.sh s1 60 3              # 1 flux, 60 s, 3 répétitions
./run_scenario.sh s2 60 3
./run_scenario.sh s4 60 3
./run_scenario.sh s8 60 3              # si la VM le permet
MIOT_CMD="..." ./run_scenario.sh coex 60 3

./summarize.py ../results/*            # tableau comparatif
```

Pour tester les scripts sans réseau 5G : `LOCAL=1 ./run_scenario.sh s4 30 1`
(tout passe par 127.0.0.1 ; ces résultats ne sont **pas** des mesures 5G).

Pour l'expérience E4 (partie 6), on applique d'abord la configuration `tc` de la partie 3
(`5g-network/qos/tc-e4.sh`), puis on ajoute une étiquette : `TAG=A`, `TAG=B`, `TAG=C`.

## 5. Méthode de mesure

Chaque répétition a deux phases :

1. **Vidéo** : N flux FFmpeg vers `receiver.py`. Pour chaque caméra, le récepteur mesure :
   - le **débit reçu** chaque seconde ;
   - les **pertes estimées** à partir des compteurs de continuité MPEG-TS (CC sur 4 bits).
     C'est une estimation : testée avec 2,15 % de datagrammes perdus, le récepteur a
     estimé 2,47 %. Elle sert à voir l'effet des pertes sur la vidéo elle-même ;
   - les **interruptions** : silence de plus de 500 ms (`GAP_MS`) sur un flux, avec leur
     durée cumulée et le plus long silence. Testé avec une coupure de 1,2 s : détectée.
2. **iPerf3 UDP** au même débit cumulé (+10 %), datagrammes de 1316 octets comme la vidéo :
   **mesure de référence** des pertes et de la gigue.

La charge CPU de la VM est enregistrée pendant les deux phases. Si le CPU approche 100 %,
les pertes viennent probablement de la VM et non du réseau simulé.

## 6. Résultats

`results/<date>_<scénario>[_<tag>]/` (non versionné) :

- `params.txt`, `cameras.csv` : paramètres exacts de l'essai (dont le commit Git) ;
- `repN/receiver.csv` : une ligne par seconde et par caméra ;
- `repN/receiver_summary.json`, `repN/iperf_udp.json`, `repN/cpu_*.csv`, `repN/ffmpeg_*.log` ;
- `summary.csv` : une ligne par répétition.

Les résultats retenus pour le rapport sont regroupés dans `experiments/results/` (partie 6).

## 7. Supervision (partie 6)

`receiver.py` expose `/metrics` sur le port 8080 (job Prometheus `video`) :
`video_rx_bitrate_kbps`, `video_rx_bytes_total`, `video_cc_errors_total`,
`video_ts_lost_estimated_total`, `video_interruptions_total`,
`video_interruption_seconds_total`, `video_max_gap_seconds`, `video_last_packet_age_seconds`,
avec les labels `camera` et `port`. Pendant un essai, l'adresse est `172.30.0.20:8080`
sur `dn-5g` ; Prometheus le lit par la cible `video` (`host.minikube.internal:8080`).

## 8. Choix retenus avec l’équipe

- **Partie 3** : le récepteur est en 172.30.0.20 sur `dn-5g` (172.30.0.10 est le courtier MQTT).
- **Partie 4** : pendant `coex`, les agents MIoT sont lancés avec `run_agents.sh`
  (dans `ue-miot`, ou dans `ue-embb` pour la configuration A de l'essai E4). Les pertes MIoT
  sont mesurées côté partie 4 (`subscriber.py`).
- **Partie 6** : le récepteur expose `/metrics` sur le port 8080, cible Prometheus `video` (`host.minikube.internal:8080`).
- Les débits des caméras sont des ordres de grandeur pour des caméras IP H.264,
  pas des valeurs imposées par un cahier des charges.

## 9. Limites

- Réseau radio simulé : UERANSIM ne modélise ni la propagation ni le partage de ressources
  radio. Les résultats montrent le comportement de la pile logicielle sur la VM, pas celui
  d'une vraie cellule 5G ; on ne les attribue pas à une amélioration du réseau 5G.
- Une seule VM : émetteur, cœur et récepteur se partagent le même CPU.
