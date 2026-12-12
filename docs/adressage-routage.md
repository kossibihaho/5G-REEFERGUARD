# Dossier d'adressage et de routage

## Plan d'adressage

| Réseau | Plage | Éléments | Rôle |
|---|---|---|---|
| Accès radio simulé | 10.200.0.0/24 | pont `br-ran` : 10.200.0.1 (hôte, gNodeB) ; `ue-embb` : 10.200.0.11 ; `ue-miot` : 10.200.0.12 | lien gNodeB - UE |
| Slice eMBB (DNN `internet`) | 10.45.0.0/16 | `ogstun` : 10.45.0.1 ; UE : 10.45.0.x | trafic vidéo |
| Slice MIoT (DNN `miot`) | 10.46.0.0/16 | `ogstun2` : 10.46.0.1 ; UE : 10.46.0.x | trafic capteurs |
| Réseau de données | 172.30.0.0/24 | réseau Docker `dn-5g`, passerelle 172.30.0.1 ; courtier MQTT : 172.30.0.10 | services applicatifs |
| Cœur 5G | 127.0.0.x | AMF (NGAP) : 127.0.0.5:38412 ; gNodeB : 127.0.0.1 (N2, N3) | signalisation et GTP |

Les adresses des UE varient à chaque lancement : il faut les lire dans l'espace
de noms (`ip -br addr show uesimtun0`), jamais les coder en dur.

## Chemin du trafic

Montant (agent MQTT) :
agent dans `ue-miot` -> `uesimtun0` -> lien radio simulé (10.200.0.0/24) -> gNodeB
-> UPF -> `ogstun2` -> routage du noyau -> réseau Docker `dn-5g` -> courtier.

Descendant : courtier -> noyau -> route `10.46.0.0/16` via `ogstun2` -> UPF -> gNodeB -> UE.
Le trafic eMBB suit le même chemin avec `ue-embb` et `ogstun`.

## Règles nécessaires

- Routage IPv4 actif sur la VM (`net.ipv4.ip_forward=1`, posé par le rôle Ansible `open5gs`).
- Chaque UE est dans son espace de noms, avec une route par défaut vers `uesimtun0`
  (posée par `ran-start.sh`). Les applications se lancent avec `ip netns exec`.
- Le réseau de données Docker doit être créé avec
  `com.docker.network.bridge.gateway_mode_ipv4=nat-unprotected` : depuis Docker 28,
  l'accès direct aux conteneurs depuis une autre interface que leur pont est bloqué.
- Aucun réglage `accept_local` ni `rp_filter` n'est nécessaire.

## Pourquoi un espace de noms par UE

Voir `5g-network/ueransim/README.md`. Un UE placé directement sur la VM porte une
adresse locale de la VM : le noyau rejette ses paquets et le trafic descendant ne
traverse pas le UPF.

## Preuves

Captures et journaux : `experiments/validation/`.

## Points non traités

- Minikube crée son propre réseau Docker : le même blocage est probable, à vérifier.
- Les règles réseau ne survivent pas à un redémarrage de la VM.
