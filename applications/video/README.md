# Partie 5 : cas d'usage eMBB, vidéosurveillance du terminal

> Statut : première version des scripts, testée **sans 5G** (mode `LOCAL=1`).
> Reste à faire : l'essai sur la VM avec Open5GS + UERANSIM (parties 2 et 3).

Ce dossier simule les caméras de surveillance du terminal portuaire frigorifique.
Les caméras sont des terminaux eMBB : elles envoient leur vidéo **vers le réseau**
(sens montant) à travers l'UE UERANSIM `ue-embb` (slice SST 1, DNN `internet`).

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `config/cameras.csv` | Les 8 caméras : zone, résolution, images/s, débit cible, codec, port UDP. |
| `config/network.env` | Paramètres réseau (UE, UPF, récepteur, ports). Surchargeables par variable d'environnement. |
| `scripts/prepare_videos.sh` | Encode une fois les vidéos de test (H.264 à débit constant, MPEG-TS). |
| `scripts/setup_network.sh` | Crée le chemin UE → gNB → UPF → récepteur (netns `video-rx`). |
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
 VM unique
 ┌──────────────────────────────────────────────────────────────────────────┐
 │ ffmpeg (localaddr=10.45.0.3)                                             │
 │    │  règle ip : from 10.45.0.3 to 10.200.0.0/24 iif lo -> table 145     │
 │    ▼                                                                      │
 │ uesimtun0 ─► nr-ue ─► nr-gnb ══ GTP-U (UDP 2152) ══► UPF ─► ogstun       │
 │                                                              │ routage   │
 │                                        netns video-rx        ▼           │
 │                                ┌──────────────────────┐  vrx-host        │
 │                                │ receiver.py 10.200.0.2│◄─ 10.200.0.1    │
 │                                │ iperf3 -s, :8080      │                 │
 │                                └──────────────────────┘                  │
 └──────────────────────────────────────────────────────────────────────────┘
```

Pourquoi un espace de noms réseau ? Tout tourne sur une seule VM. Si le récepteur écoutait
sur une adresse de la VM (par exemple 10.45.0.1), le noyau livrerait les paquets directement
par la boucle locale, sans passer par la 5G. `check_path.sh` le vérifie en comptant les
paquets GTP-U pendant un ping.

Le retour (accusés TCP d'iPerf3) revient directement à la VM : **seul le sens montant est
mesuré**, ce qui correspond au trafic d'une caméra.

## 4. Mode d'emploi

Prérequis : Open5GS démarré (partie 2), gNB et UE `ue-embb` démarrés (partie 3),
`uesimtun0` présent. FFmpeg et iPerf3 sont installés par Ansible.

```bash
cd applications/video/scripts
./prepare_videos.sh 60                 # une seule fois
sudo -E ./setup_network.sh up          # chemin vidéo
sudo -E ./check_path.sh                # doit afficher "OK"
sudo -v                                # le récepteur tourne dans le netns (sudo)

./run_scenario.sh s1 60 3              # 1 flux, 60 s, 3 répétitions
./run_scenario.sh s2 60 3
./run_scenario.sh s4 60 3
./run_scenario.sh s8 60 3              # si la VM le permet
MIOT_CMD="cd ../../iot && ./run_agents.sh 20 1 70" ./run_scenario.sh coex 60 3

./summarize.py ../results/*            # tableau comparatif
sudo -E ./setup_network.sh down        # nettoyage
```

Pour tester les scripts sans réseau 5G : `LOCAL=1 ./run_scenario.sh s4 30 1`
(tout passe par 127.0.0.1 ; ces résultats ne sont **pas** des mesures 5G).

Pour l'expérience E4 (partie 6), on ajoute une étiquette : `TAG=partage`, `TAG=slice`, `TAG=tc`.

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

Les résultats retenus pour le rapport seront copiés dans `experiments/results/` (partie 6).

## 7. Supervision (partie 6)

`receiver.py` expose `/metrics` sur le port 8080 (job Prometheus `video`) :
`video_rx_bitrate_kbps`, `video_rx_bytes_total`, `video_cc_errors_total`,
`video_ts_lost_estimated_total`, `video_interruptions_total`,
`video_interruption_seconds_total`, `video_max_gap_seconds`, `video_last_packet_age_seconds`,
avec les labels `camera` et `port`. Pendant un essai, l'adresse est `10.200.0.2:8080`
(dans le netns) ; la cible `video:8080` du fichier Prometheus est à adapter avec la partie 6.

## 8. Hypothèses à valider avec l'équipe

- **Partie 3** : l'UE eMBB a l'adresse 10.45.0.3 sur `uesimtun0` (le script la lit
  automatiquement sur l'interface). `setup_network.sh` ajoute une règle de routage, un netns
  et quelques réglages `sysctl`/`iptables` sur la VM : à valider avant usage commun.
- **Partie 2** : l'UPF route le sous-réseau 10.45.0.0/16 par `ogstun` (configuration
  Open5GS par défaut). Le sous-réseau du récepteur, 10.200.0.0/24, ne doit pas être déjà utilisé.
- **Partie 4** : la commande exacte pour lancer les agents MIoT pendant le scénario `coex`
  (broker, identifiants). Les pertes MIoT sont mesurées côté partie 4 (`subscriber.py`).
- **Partie 6** : le port 8080 et le nom de la cible Prometheus.
- Les débits des caméras sont des ordres de grandeur pour des caméras IP H.264,
  pas des valeurs imposées par un cahier des charges.

## 9. Limites

- Réseau radio simulé : UERANSIM ne modélise ni la propagation ni le partage de ressources
  radio. Les résultats montrent le comportement de la pile logicielle sur la VM, pas celui
  d'une vraie cellule 5G ; on ne les attribue pas à une amélioration du réseau 5G.
- Une seule VM : émetteur, cœur et récepteur se partagent le même CPU.
