# Essai E0 : enregistrement massif d'UE

## Objectif

Mesurer combien d'UE simulés (UERANSIM) peuvent s'enregistrer et ouvrir une session PDU
auprès d'Open5GS sur la VM de test (limites du banc d'essai, question 5 du cahier).

## Protocole

`sudo ./run_e0.sh 10 25 50 100` : pour chaque palier N, le script redémarre l'AMF, le SMF et le UPF,
lance le gNodeB, puis N UE dans l'espace de noms `ue-embb` (`nr-ue -n N -t cadence -r`).
Il relève le CPU et la RAM de la VM chaque seconde, et compte les UE enregistrés côté UERANSIM
et côté cœur (compteurs `fivegs_amffunction_rm_registeredsubnbr` de l'AMF et
`fivegs_smffunction_sm_sessionnbr` du SMF).

Paramètres : `TEMPO` (ms entre deux UE, 100 par défaut), `STABLE` (arrêt après ce nombre de
secondes sans nouvel UE, 90 s par défaut), `TIMEOUT`.

Environnement : VM de 4 vCPU et 7941 Mo de RAM, Open5GS 2.8.0~noble5, UERANSIM v3.2.7
(commit 1d1e154f869260b5e98f6905827b1bd9b8663afc), Ubuntu 24.04.

## Résultats (VirtualBox en VT-x, 14/12/2026)

Synthèse : `resultats_E0.csv` (colonnes : run, tempo_ms, ue_demandes, ue_enregistres, taux_pct,
cause_arret, delai_dernier_ue_s, cpu_max_pct, mem_max_mo, rejets, retransmissions, abandons).
Run `20261214_170726`, cadence 100 ms.

| UE demandés | Enregistrés | Sessions PDU | CPU max (%) | Observation |
|---|---|---|---|---|
| 10 | 10 | 10 | 23 | complet |
| 25 | 25 | 25 | 32 | complet |
| 50 | 50 | 50 | 21 | complet |
| 100 | 98 | 98 | 63 | 2 UE bloqués en service limité |
| 200 | 198 | 198 | 69 | 2 UE bloqués en service limité, aucun plantage du gNodeB |

Aucun rejet ni retransmission ; l'AMF et le SMF comptent les mêmes UE que UERANSIM.

## Campagne finale (19/12/2026)

Run `20261219_201142`, cadence 100 ms, dépôt `8a2200b` (preuves : `preuves/vtx_20261219_201142/`). Ce sont les résultats du rapport (§4.2).

| UE demandés | Enregistrés | Sessions PDU | CPU moyen / max (%) | Mémoire max (Mo) | Observation |
|---|---|---|---|---|---|
| 10 | 10 | 10 | 25 / 45 | 1 905 | complet |
| 25 | 25 | 25 | 29 / 61 | 1 865 | complet |
| 50 | 50 | 50 | 36 / 66 | 1 876 | complet |
| 100 | 97 | 97 | 29 / 78 | 1 923 | 3 UE bloqués en service limité |
| 200 | 198 | 198 | 35 / 95 | 2 092 | 2 UE bloqués en service limité |

Aucun rejet ni retransmission ; l’AMF et le SMF comptent les mêmes UE que UERANSIM.

## Lecture

- Jusqu'à 50 UE, tous les UE s'enregistrent et ouvrent leur session PDU.
- À 100 et 200 UE, 2 UE retiennent la cellule comme « acceptable » au lieu de « convenable » et restent en
  service limité (`MM-DEREGISTERED/LIMITED-SERVICE`), sans tenter d'enregistrement. Cause très probable :
  une concurrence au démarrage dans UERANSIM v3.2.7 (le NAS réveille la couche RRC avant de publier le PLMN
  choisi), corrigée dans la v3.4.0 (commit `3fbcbfc3`). Ce n'est pas une limite de capacité du cœur ni du RAN.
- À 200 UE, la VM reste loin de la saturation (CPU max 69 %, environ 1 Go de RAM).
- Les agents applicatifs de l'essai E1 peuvent se placer derrière un seul UE.

## Historique

Une première campagne (12/12) avait été faite avec VirtualBox en mode NEM (au-dessus de Hyper-V) : la VM
se figeait sous charge, d'où des pertes de lien et deux plantages du gNodeB, non reproduits en VT-x.
Ses résultats ont été retirés du dépôt ; la cause est décrite dans `docs/Kossi.md`, §9.

## Pièces justificatives (`preuves/`)

- `vtx_20261214_170726/` : résumé par palier (`resume.csv`) et paramètres de l'essai (`parametres.txt`).
- `vtx_20261219_201142/` : même contenu pour la campagne finale du 19/12.

## Non conservé

Les sorties brutes de chaque palier (journaux du gNodeB, des UE, de l'AMF, du SMF et du UPF,
métriques) sont régénérables avec `run_e0.sh` et ignorées par Git (`experiments/E0/runs/`).
