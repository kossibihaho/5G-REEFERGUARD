# Analyse des résultats : campagne finale du 19/12/2026

Ces résultats sont ceux du chapitre 4 du rapport. Ils remplacent ceux de la campagne des 16 et 17/12 (goulot à 8 Mbit/s, sans configuration B), qui restent consultables dans l’historique Git.

## 1. Plateforme

| Élément | Valeur |
|---|---|
| VM | Ubuntu 24.04 (noyau 6.8.0-155), 4 vCPU, 8 Go (7,9 Go utilisables), VirtualBox en VT-x |
| Cœur 5G | Open5GS 2.8.0, MongoDB 4.4.18 |
| RAN simulé | UERANSIM v3.2.7 (commit 1d1e154) |
| Version du dépôt | commit `8a2200b` |
| Répétitions | **une seule par essai** (le plan d’évaluation en prévoyait trois) |

Données brutes : [`experiments/campagne_20261219/`](../campagne_20261219/). Procédure : [`experiments/GUIDE_CAMPAGNE.md`](../GUIDE_CAMPAGNE.md).

## 2. B0 : capacité du lien simulé (`resultats_B0_capacite.csv`)

iPerf3 UDP depuis l’UE eMBB, 30 s par palier, datagrammes de 1 316 octets, sans `tc`.

| Débit demandé (Mbit/s) | 2 | 5 | 10 | 15 | 20 | 30 | 40 | 50 | 60 |
|---|---|---|---|---|---|---|---|---|---|
| Pertes (%) | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0,018 | 0 |
| CPU max (%) | 52 | 58 | 66 | 74 | 79 | 84 | 86 | 88 | 91 |

Le lien transporte jusqu’à 60 Mbit/s sans perte notable, avec une gigue inférieure à 1 ms. La limite du banc est le processeur de la VM, pas le lien.

## 3. E0 : enregistrement d’UE (`experiments/E0/resultats_E0.csv`, run `20261219_201142`)

| UE lancés | 10 | 25 | 50 | 100 | 200 |
|---|---|---|---|---|---|
| UE enregistrés (sessions PDU) | 10 | 25 | 50 | 97 | 198 |
| CPU max (%) | 45 | 61 | 66 | 78 | 95 |

Aucun rejet ni retransmission. Les UE manquants restent en service limité (défaut d’UERANSIM v3.2.7, corrigé en v3.4.0).

## 4. E1 : capacité de collecte MIoT (`resultats_E1.csv`)

Agents dans l’UE MIoT, 1 message/s pendant 60 s, sans vidéo ni `tc`.

| Agents | 10 | 25 | 50 | 100 | 200 | 300 |
|---|---|---|---|---|---|---|
| Livraison | 100 % | 100 % | 100 % | 100 % | 100 % | 100 % |
| Délai moyen (p95), ms | 6 (11) | 6 (13) | 6 (12) | 8 (16) | 13 (37) | 18 (29) |
| CPU moyen (%) | 22 | 26 | 31 | 39 | 52 | 62 |

41 100 messages publiés, tous enregistrés. Le CPU max (98 à 100 %) n’apparaît qu’au lancement simultané des agents Python.

## 5. E2 : capacité de transport vidéo (`resultats_E2.csv`)

| Caméras | 1 | 2 | 4 | 8 |
|---|---|---|---|---|
| Débit attendu (Mbit/s) | 2 | 6 | 9,5 | 19 |
| Débit reçu (Mbit/s) | 2,12 | 6,30 | 10,01 | 19,99 |
| Pertes iPerf3 | 0 % | 0 % | 0 % | 0 % |
| Interruptions | 0 | 0 | 0 | 0 |

Sans goulot, huit caméras (environ 20 Mbit/s) passent sans dégradation.

## 6. E3 : coexistence au goulot partagé de 10 Mbit/s (`resultats_E3.csv`)

50 agents (130 messages chacun) et 8 caméras (19 Mbit/s).

| Phase | Livraison MIoT | Délai MIoT moyen (p95) | Débit vidéo reçu | Pertes iPerf3 |
|---|---|---|---|---|
| MIoT seul | 100 % (6 500/6 500) | 6 ms (15 ms) | – | – |
| Vidéo seule | – | – | 9,37 Mbit/s | 53,7 % |
| MIoT et vidéo | 100 % (6 500/6 500) | 5,8 s (44,5 s) | 9,42 Mbit/s | 54,3 % |

La vidéo ne fait perdre aucune mesure (MQTT sur TCP, QoS 1), mais elle multiplie leur délai par près de mille.

## 7. E4 : apport de la différenciation (`resultats_E4.csv`)

Même charge que E3, goulot de 10 Mbit/s, 2 Mbit/s garantis au MIoT en C. iPerf3 : 1 Mbit/s MIoT (datagrammes de 200 octets) en même temps que 15 Mbit/s eMBB, 30 s.

| Configuration | Livraison | Délai MIoT moyen (p95) | Pertes MIoT iPerf3 | Débit vidéo reçu |
|---|---|---|---|---|
| A : trafic partagé (`shared`, agents dans `ue-embb`) | 100 % | 8,5 s (48,1 s) | 26 % | 9,26 Mbit/s |
| B : tranches seules (`shared`, agents dans `ue-miot`) | 100 % | 5,9 s (39,2 s) | 38 % | 9,40 Mbit/s |
| C : tranches et priorité (`prio`, agents dans `ue-miot`) | 100 % | 5 ms (13 ms) | 0 % | 9,30 Mbit/s |

En C, la classe MIoT (1:10) ne rejette aucun paquet ; tous les rejets portent sur la classe eMBB (1:20). Les tranches seules ne protègent pas le MIoT ; les tranches associées à la priorité `tc` ramènent son délai au niveau mesuré sans vidéo, sans perte de débit vidéo. Le délai des mesures au fil de l’essai est dans `experiments/campagne_20261219/e4_delais.csv`.

## 8. Limites

- Une seule répétition par essai : l’écart entre A et B n’est pas interprétable ; celui entre B et C (facteur supérieur à mille) l’est.
- RAN simulé (UERANSIM) : pas de radio réelle.
- La priorité vient de Linux `tc` à un goulot créé pour l’essai, pas du slicing 3GPP.
- Une seule machine : toutes les fonctions partagent le même processeur.
- Le récepteur vidéo sous-estime les pertes au goulot (15 à 17 % contre 54 % pour iPerf3).
