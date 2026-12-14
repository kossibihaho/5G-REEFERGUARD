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
secondes sans nouvel UE : 30 s pour les essais à 100 ms, 90 s pour ceux à 300 et 1000 ms), `TIMEOUT`.

Environnement : VM de 4 vCPU et 7941 Mo de RAM, Open5GS 2.8.0~noble5, UERANSIM v3.2.7
(commit 1d1e154f869260b5e98f6905827b1bd9b8663afc), Ubuntu 24.04.

## Résultats

Synthèse complète : `resultats_E0.csv` (colonnes : run, tempo_ms, ue_demandes, ue_enregistres,
taux_pct, cause_arret, delai_dernier_ue_s, cpu_max_pct, mem_max_mo, rejets, retransmissions, abandons).
La colonne `run` est l'horodatage du dossier de sortie du script ; ces dossiers ne sont pas versionnés.

| UE demandés | Cadence (ms) | Enregistrés | Observation |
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

## Lecture

- UERANSIM et le cœur comptent les mêmes UE à chaque essai ; aucun rejet.
- Le taux d'enregistrement baisse quand N augmente, quelle que soit la cadence.
- Palier de 10 UE : 8 sessions PDU en 1,2 s, puis un trou de 16,4 s avant les 2 dernières
  (`preuves/palier10_horodatages_sessions_pdu.txt`). Le minuteur T3580 de la demande de session
  d'UERANSIM vaut 16 s : ces deux demandes ont été perdues puis retransmises. La colonne
  `smf_sessions` de `preuves/palier10_t3580_ressources.csv` reste à 8 alors que l'AMF compte 10.
  La cause de la perte initiale est inconnue (aucune erreur dans les journaux du SMF et du UPF).
- Les UE manquants affichent `Cell selection failure` et le gNodeB journalise des `signal lost`.
  Le lien radio simulé est déclaré perdu après 2 s sans battement. Hypothèses non tranchées :
  limite de conception d'UERANSIM (un fil de traitement du lien côté gNodeB, plusieurs fils par UE)
  ou limite de la VM.
  Mise à jour du 14/12 : la VM tournait en mode NEM (VirtualBox au-dessus de Hyper-V) et le noyau a
  enregistré des pauses de la VM (jusqu'à 333 s). Cause probable des pertes de lien, à confirmer en
  refaisant E0 après correction de l'hôte (voir `docs/partie3-acces-5g.md`, §9).
- Le gNodeB a planté deux fois (au moins 100 UE) : `preuves/crash_gnb_dmesg.txt` et, pour le premier
  plantage (200 UE) : `nr-gnb[13125]: segfault at 7faee29135c1 ip 00005d08a17accc8 sp 00007fa9337fdd60
  error 4 in nr-gnb[5d08a176a000+1cc000] likely on CPU 1 (core 1, socket 0)`.
- Les agents applicatifs de l'essai E1 peuvent se placer derrière un seul UE : cette limite
  ne les bloque pas.

## Pièces justificatives (`preuves/`)

- `palier10_horodatages_sessions_pdu.txt`, `palier10_t3580_ressources.csv` : retransmission T3580.
- `palier100_ressources.csv` : CPU et RAM de la VM, chaque seconde, pendant 100 UE à 100 ms.
- `crash_gnb_dmesg.txt` : plantage du gNodeB.

## Non conservé

Les sorties brutes de chaque palier (journaux du gNodeB, des UE, de l'AMF, du SMF et du UPF,
métriques) sont régénérables avec `run_e0.sh` et ignorées par Git (`experiments/E0/runs/`).
