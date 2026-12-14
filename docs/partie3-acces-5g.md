# Partie 3 : réseau d'accès 5G simulé (UERANSIM)

## 1. Objectif et périmètre

Cette partie fournit le réseau d'accès simulé (gNodeB et UE) connecté au cœur
5G Open5GS (partie 2), et le chemin réseau par lequel passeront les applications
des parties 4 et 5 (agents MQTT, vidéo). Elle couvre aussi l'essai E0
(enregistrement massif d'UE), le plan d'adressage et les règles tc de l'essai E4.

Hors périmètre : le cœur 5G (partie 2), les applications (parties 4 et 5), la
campagne E1 à E4 et son analyse (partie 6), toute radio réelle.

## 2. Versions et environnement

| Élément | Valeur |
|---|---|
| UERANSIM | v3.2.7, commit 1d1e154f869260b5e98f6905827b1bd9b8663afc |
| Open5GS | 2.8.0~noble5 (PPA open5gs/latest) |
| Système | Ubuntu 24.04, noyau 6.8.0-155-generic |
| Docker | 29.10.1 |
| VM de test | 4 vCPU, 7941 Mo de RAM |

## 3. Architecture

    VM reeferguard-vm01

    espace de noms ue-embb              espace de noms ue-miot
    nr-ue  SST 1, DNN internet          nr-ue  SST 3, DNN miot
    uesimtun0  10.45.0.x                uesimtun0  10.46.0.x
         |                                   |
         +-------- pont br-ran 10.200.0.1/24 -+      lien radio simulé (UDP)
                           |
                   nr-gnb (sur l'hôte)
                     | NGAP -> AMF 127.0.0.5:38412
                     | GTP-U
                    UPF (Open5GS)
                     |-- ogstun   10.45.0.1/16  (slice eMBB)
                     |-- ogstun2  10.46.0.1/16  (slice MIoT)
                           | routage du noyau
                   pont Docker dn-5g 172.30.0.0/24
                     conteneurs : courtier MQTT, récepteur vidéo

Chaque UE tourne dans son propre espace de noms réseau. Un UE placé directement
sur la VM porte une adresse locale de la VM : le noyau rejette ses paquets
(source locale) et le trafic descendant ne repasse pas par le UPF. Voir
`experiments/validation/EXPERIENCE-01-chemin-5G.md` (section 6).

## 4. Fichiers livrés

| Fichier | Rôle |
|---|---|
| `5g-network/ueransim/config/gnb.yaml` | gNodeB : PLMN 999/70, TAC 1, slices SST 1 et 3 |
| `5g-network/ueransim/config/ue-embb.yaml`, `ue-miot.yaml` | les deux UE de référence |
| `5g-network/ueransim/ran-netns.sh` | crée le pont `br-ran` et les espaces de noms |
| `5g-network/ueransim/ran-start.sh` | lance le gNodeB et les UE, avec vérification de chaque étape |
| `5g-network/ueransim/README.md` | pourquoi des espaces de noms, utilisation |
| `infrastructure/ansible/roles/ueransim`, `ueransim.yml` | installation d'UERANSIM à version figée |
| `infrastructure/ansible/roles/dn5g`, `ran.yml` | réseau Docker `dn-5g` et enchaînement des rôles |
| `docs/adressage-routage.md` | plan d'adressage et chemin du trafic |
| `experiments/E0/run_e0.sh` | essai d'enregistrement massif d'UE (résultats agrégés dans `resultats_E0.csv`, pièces justificatives dans `preuves/`) |
| `experiments/validation/` | captures et explications de l'expérience 1 |
| `5g-network/qos/` | règles tc de l'essai E4 et leur documentation |

## 5. Mise en œuvre

    ansible-playbook -i infrastructure/ansible/inventory.ini infrastructure/ansible/site.yml --ask-become-pass
    ansible-playbook -i infrastructure/ansible/inventory.ini infrastructure/ansible/open5gs.yml --ask-become-pass
    ansible-playbook -i infrastructure/ansible/inventory.ini infrastructure/ansible/ran.yml --ask-become-pass
    sudo 5g-network/ueransim/ran-start.sh start       # gNodeB + 2 UE
    sudo 5g-network/ueransim/ran-start.sh status
    sudo 5g-network/ueransim/ran-start.sh stop        # ou clean (supprime aussi les espaces de noms)

Journaux : `/var/log/reeferguard/`. Les règles réseau ne survivent pas à un
redémarrage de la VM : relancer `ran-start.sh start`.

## 6. Configuration

- gNodeB : AMF 127.0.0.5:38412, lien radio simulé sur 10.200.0.1, slices SST 1 et SST 3.
- UE eMBB : `imsi-999700000000001`, DNN `internet`, slice SST 1.
- UE MIoT : `imsi-999700000000002`, DNN `miot`, slice SST 3.
- Aucun SD (Slice Differentiator) n'est utilisé.
- Les clés (K, OPc) sont les valeurs fictives de laboratoire des exemples d'UERANSIM
  et d'Open5GS ; aucun secret réel n'est versionné.
- Les adresses des UE changent à chaque lancement : les lire dans l'espace de noms
  (`ip netns exec ue-embb ip -br addr show uesimtun0`), ne jamais les coder en dur.

## 7. Slices côté accès (CA-05)

Le journal de l'AMF confirme que chaque UE est servi dans sa slice et son DNN :

    UE SUPI[imsi-999700000000001] DNN[internet] S_NSSAI[SST:1 SD:0xffffff]
    UE SUPI[imsi-999700000000002] DNN[miot]     S_NSSAI[SST:3 SD:0xffffff]

Les sessions utilisent des sous-réseaux et des interfaces distincts (10.45.0.0/16 sur
`ogstun`, 10.46.0.0/16 sur `ogstun2`). Ces slices ne réservent aucune bande passante
et n'isolent aucune ressource radio.

## 8. Essais réalisés

### 8.1 Expérience 1 : chemin 5G de bout en bout

Ping, service HTTP et message MQTT traversent le UPF dans les deux sens. Le trafic de
l'UE MIoT passe par `ogstun2` et jamais par `ogstun`. Détails et captures :
`experiments/validation/EXPERIENCE-01-chemin-5G.md`.

### 8.2 E0 : enregistrement massif d'UE

| UE demandés | Cadence (ms entre deux UE) | Enregistrés | Observation |
|---|---|---|---|
| 10 | 100 | 10 | complet |
| 25 | 100 | 25 | complet |
| 50 | 100 | 49 | |
| 100 | 100 | 99, puis 95 | deux essais |
| 100 | 300 | 95 | |
| 100 | 1000 | 95 | gNodeB planté |
| 150 | 100 | 140 | |
| 150 | 1000 | 135 | |
| 200 | 100 | non relevé | essai interrompu, gNodeB planté (`preuves/crash_gnb_dmesg.txt`) |
| 200 | 1000 | 172 | |

Les essais ci-dessus (12/12) ont été faits avec VirtualBox en mode NEM : la VM se figeait sous charge
(voir `docs/partie3-acces-5g.md`, §9). Essai refait le 14/12 avec VirtualBox en VT-x
(run `20261214_170726`, cadence 100 ms) :

| UE demandés | Enregistrés | Sessions PDU | CPU max (%) | Observation |
|---|---|---|---|---|
| 10 | 10 | 10 | 23 | complet |
| 25 | 25 | 25 | 32 | complet |
| 50 | 50 | 50 | 21 | complet |
| 100 | 98 | 98 | 63 | 2 UE bloqués en service limité |
| 200 | 198 | 198 | 69 | 2 UE bloqués en service limité, aucun plantage du gNodeB |

Aucun rejet ni retransmission ; l'AMF et le SMF comptent les mêmes UE que UERANSIM.
Pièces : `experiments/E0/preuves/vtx_20261214_170726/`.
Les UE manquants ont retenu la cellule comme « acceptable » au lieu de « convenable » et sont restés en
service limité (`MM-DEREGISTERED/LIMITED-SERVICE`), sans tenter d'enregistrement. Cause très probable :
une concurrence au démarrage dans UERANSIM v3.2.7 (le NAS réveille la couche RRC avant de publier le PLMN
choisi), corrigée dans la v3.4.0 (commit `3fbcbfc3`). Ce n'est pas une limite de capacité du cœur ni du RAN.

Constats :
- À chaque essai, UERANSIM et le cœur (AMF, SMF) comptent les mêmes UE ; aucun rejet.
- Le taux d'enregistrement baisse quand le nombre d'UE augmente, quelle que soit la cadence testée.
- Les UE manquants affichent `Cell selection failure` ; le gNodeB journalise des `signal lost`
  en série. Dans le code d'UERANSIM, le lien radio simulé est déclaré perdu après 2 s sans
  battement. La cause n'est pas établie : limite de conception du simulateur (un seul fil
  de traitement du lien côté gNodeB, plusieurs fils par UE) ou limite de la VM de 4 vCPU.
- Le gNodeB a planté 2 fois sur une dizaine d'essais (segmentation fault), avec au moins 100 UE.
- Pour le projet : les agents applicatifs de E1 peuvent se placer derrière un seul UE,
  la limite observée ne les bloque donc pas.

### 8.3 Règles tc (essai E4)

Script et documentation dans `5g-network/qos/`. Validé avec du trafic réel sur une paire
d'interfaces virtuelles, puis sur la chaîne 5G complète le 14/12 :

| Mode | eMBB (15 Mbit/s envoyés) | MIoT (1 Mbit/s envoyé, paquets de 200 o) |
|---|---|---|
| `off` | 15,0 Mbit/s reçus, 0 % de pertes | 1,0 Mbit/s reçu, 0 % de pertes |
| `shared` | 9,2 à 9,7 Mbit/s reçus, 35 à 39 % de pertes | 44 % de pertes ; si l'eMBB démarre avant, la connexion de contrôle d'iPerf3 n'aboutit pas |
| `prio` | 8,8 Mbit/s reçus, 41 % de pertes | 1,0 Mbit/s reçu, 0 % de pertes |

Conditions : `RATE=10`, `IOT_RATE=2`, deux UE émettant simultanément (eMBB dans `ue-embb`, MIoT dans
`ue-miot`), VirtualBox en VT-x, aucune perte de lien. Mesures : `experiments/validation/tc_e4/`.

## 9. Limites

- UERANSIM n'émule pas les couches radio sous RRC ; aucune isolation radio.
- Chiffrement NAS nul (NEA0, réglage par défaut de l'AMF).
- Tout tourne sur une seule VM : les délais mesurés (3 à 6 ms) ne représentent pas une radio réelle.
- Docker 28 et suivants bloque l'accès direct aux conteneurs depuis une autre interface que
  leur pont ; le réseau `dn-5g` est créé en mode `nat-unprotected` pour cette raison.
  Minikube crée son propre réseau Docker : même blocage probable, à vérifier.
- Les règles tc ne s'appliquent qu'au sens montant.
- Pertes du lien radio simulé sous charge (`signal lost`, `Radio link failure`, sur tous les UE à la fois) :
  cause identifiée côté hôte. La VM tournait en mode NEM (VirtualBox au-dessus de Hyper-V, journal
  VirtualBox : `HMR3Init: Attempting fall back to NEM: VT-x is not available` ; VBS active sur l'hôte
  Windows). Le noyau de la VM a enregistré des pauses (`clocksource: Long readout interval`) de 1,6 s,
  4,1 s et 333,6 s, la dernière pendant un essai à 20 Mbit/s. UERANSIM déclare le lien perdu après 2 s
  sans battement, mesurées à l'heure murale : une pause de la VM suffit à couper tous les UE.
  Les paliers mesurés dans ce mode (`experiments/validation/capacite_ran/`) ne représentent donc pas
  la capacité du RAN simulé. Corrigé le 14/12 (Hyper-V et VBS désactivés, VirtualBox en VT-x) : 30 Mbit/s
  sans perte ni coupure, aucune pause de la VM (`experiments/validation/capacite_ran_vtx/`).
  Prérequis du banc : VirtualBox doit utiliser VT-x (`HMR3Init: VT-x` dans le journal de la VM).

## 10. Critères d'acceptation

| Critère | État |
|---|---|
| CA-04 : gNodeB et UE réalisent les procédures de connexion | Satisfait : journaux dans l'expérience 1 et résultats dans `experiments/E0/` |
| CA-05 : profils de slice configurés, comportement réellement supporté vérifié | Satisfait avec limites : slices et DNN observés dans l'AMF, pas de réservation de ressources |
| CA-09 : UE simulés distingués des agents applicatifs | Documenté : E0 compte des UE, les agents seront placés derrière un UE |
| CA-10 : limites de l'émulation et portée des résultats | Section 9 ci-dessus, à reprendre dans le rapport |

## 11. Dépannage

| Symptôme | Piste |
|---|---|
| `ran-start.sh` : « NG Setup procedure is successful » absent | le cœur ne tourne pas : `systemctl is-active open5gs-amfd open5gs-upfd` |
| Un UE n'obtient pas de session | abonné absent de la base, ou clé/DNN différents du fichier UE |
| Ping vers le conteneur : « invalid IP » ou « Temporary failure in name resolution » | le conteneur de test est arrêté : `docker ps -a`, puis `docker start` |
| Espace de noms résiduel après un incident | `sudo 5g-network/ueransim/ran-start.sh clean`, puis relancer |

## 12. À faire

- Avant la campagne E1 à E4 : monter UERANSIM en v3.4.0 (correctif `3fbcbfc3` des UE bloqués en service limité),
  puis refaire le chemin 5G, l'essai tc et E0.
- Lancer les agents MQTT et la vidéo dans les espaces de noms `ue-miot` et `ue-embb` (parties 4 et 5).
