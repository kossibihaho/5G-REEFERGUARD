# Gabarit de fiche d’essai

Une fiche par essai et par répétition. Les fichiers `*_parametres.txt` de `experiments/campagne_20261219/` et les `params.txt` de chaque scénario vidéo contiennent déjà ces informations pour la campagne finale.

## Identification

| Champ | Valeur |
|---|---|
| Essai (B0, E0 à E4) et configuration (A, B, C…) | |
| Répétition | 1 / 2 / 3 |
| Date et heure (UTC) | |
| Opérateur | |
| Commit du dépôt (`git rev-parse --short HEAD`) | |

## Plateforme

| Champ | Valeur |
|---|---|
| VM (vCPU, mémoire, noyau) | |
| Hyperviseur en VT-x (oui / non) | |
| Versions Open5GS / UERANSIM | |
| Règle `tc` (`off`, `shared`, `prio`), `RATE`, `IOT_RATE` | |

## Charge

| Champ | Valeur |
|---|---|
| Nombre d’UE (et namespace utilisé) | |
| Nombre d’agents MIoT, cadence, messages par agent | |
| Nombre de flux vidéo (scénario s1, s2, s4, s8) | |
| Durée de chaque phase (vidéo, iPerf3) | |

## Résultats

| Mesure | Valeur | Fichier source |
|---|---|---|
| Messages publiés / reçus, taux de livraison | | |
| Délai MIoT moyen et p95 | | |
| Débit vidéo reçu, pertes estimées, interruptions | | |
| iPerf3 : débit, pertes, gigue | | |
| CPU moyen / max, mémoire max | | |
| Compteurs `tc` (paquets envoyés et rejetés par classe) | | |

## Observations

Incidents (UE déconnecté, relance du RAN, essai écarté et pourquoi) :
