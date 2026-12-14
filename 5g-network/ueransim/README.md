# Réseau d'accès simulé (UERANSIM)

gNodeB et UE simulés (UERANSIM v3.2.7) connectés au cœur Open5GS de la partie 2.
Documentation complète de la partie 3 : `docs/partie3-acces-5g.md`.
Plan d'adressage : `docs/adressage-routage.md`.

## Fichiers

| Fichier | Rôle |
|---|---|
| `config/gnb.yaml` | gNodeB : PLMN 999/70, TAC 1, slices SST 1 et SST 3, AMF 127.0.0.5:38412 |
| `config/ue-embb.yaml` | UE eMBB : `imsi-999700000000001`, DNN `internet`, SST 1 |
| `config/ue-miot.yaml` | UE MIoT : `imsi-999700000000002`, DNN `miot`, SST 3 |
| `ran-netns.sh` | Crée le pont `br-ran` (10.200.0.1/24) et un espace de noms par UE |
| `ran-start.sh` | Lance le gNodeB puis les UE, en vérifiant chaque étape |

## Pourquoi un espace de noms réseau par UE

Un UE lancé directement sur la VM reçoit une adresse (10.45.0.x ou 10.46.0.x) qui devient
une adresse locale de la VM. Le noyau rejette alors ses paquets venant de `ogstun`
(source locale) et le trafic descendant ne repasse pas par le UPF : les mesures ne
traversent pas la 5G. Dans son propre espace de noms, l'UE n'a qu'une route, vers
`uesimtun0`, et tout son trafic passe par le gNodeB et le UPF dans les deux sens.
Essais détaillés : `experiments/validation/EXPERIENCE-01-chemin-5G.md`, section 6.

## Utilisation

Prérequis : cœur Open5GS démarré, abonnés créés, UERANSIM installé
(`infrastructure/ansible/ran.yml`, lancé depuis `infrastructure/ansible/`).

    sudo 5g-network/ueransim/ran-start.sh start    # gNodeB + 2 UE
    sudo 5g-network/ueransim/ran-start.sh status   # adresses uesimtun0 de chaque UE
    sudo 5g-network/ueransim/ran-start.sh stop     # arrête gNodeB et UE
    sudo 5g-network/ueransim/ran-start.sh clean    # arrête et supprime pont et espaces de noms

Lancer une application à travers la 5G :

    sudo ip netns exec ue-miot  <commande>          # trafic MIoT, slice SST 3
    sudo ip netns exec ue-embb  <commande>          # trafic eMBB, slice SST 1

Les adresses des UE changent à chaque lancement : les lire avec
`sudo ip netns exec ue-embb ip -br addr show uesimtun0`, ne jamais les coder en dur.
Journaux : `/var/log/reeferguard/` (gnb.log, ue-embb.log, ue-miot.log).

## Limites

- Simulation logicielle : aucune couche radio sous RRC, aucune isolation radio entre slices.
- Les espaces de noms et le pont ne survivent pas à un redémarrage : relancer `ran-start.sh start`.
- Nombre d'UE enregistrés mesuré par l'essai E0 (`experiments/E0/`), distinct du nombre d'agents applicatifs.
- Hôte Windows : VirtualBox doit utiliser VT-x. Si Hyper-V ou la VBS sont actifs (mode NEM), la VM se fige
  sous charge et tous les UE perdent le lien (voir `docs/partie3-acces-5g.md`, §9).
