# Analyse des résultats expérimentaux — 5G-REEFERGUARD

## 1. Environnement expérimental

Les essais ont été réalisés sur une VM Ubuntu 24.04 disposant de 4 vCPU et de 8 Go de RAM, avec une architecture intégrant Open5GS, UERANSIM, Docker, Kubernetes, Prometheus et Grafana.

## 2. E1 — Montée en charge MIoT

| Agents | Messages attendus | Messages reçus | Livraison |
|---:|---:|---:|---:|
| 10 | 600 | 600 | 100 % |
| 25 | 1 500 | 1 500 | 100 % |
| 50 | 3 000 | 3 000 | 100 % |
| 100 | 6 000 | 6 000 | 100 % |

Chaque agent transmet un message par seconde pendant environ 60 secondes.

Les résultats montrent que l'architecture supporte jusqu'à 100 agents IoT simultanés derrière un UE MIoT, sans perte de messages enregistrés. Le seuil de saturation n'a pas été atteint dans ces conditions.

## 3. E2 — Montée en charge eMBB

| Flux | Débit reçu (Mbps) | Pertes UDP (%) | Gigue (ms) | Interruptions | CPU moyen (%) |
|---:|---:|---:|---:|---:|---:|
| 1 | 2,118 | 0 | 0,621 | 0 | 19,3 |
| 2 | 6,299 | 0 | 0,302 | 0 | 18,9 |
| 4 | 10,010 | 0,042 | 0,189 | 0 | 21,8 |
| 8 | 20,015 | 0,164 | 0,538 | 0 | 31,2 |

L'augmentation du nombre de flux entraîne une augmentation globale de la consommation CPU et des pertes UDP mesurées par iPerf3.

Avec huit caméras, le CPU atteint ponctuellement 98 %. Cependant, aucune interruption vidéo n'est détectée.

## 4. E3 — Coexistence MIoT et eMBB

| Indicateur | Vidéo seule | Coexistence |
|---|---:|---:|
| Caméras | 4 | 4 |
| Agents MIoT | 0 | 20 |
| Débit vidéo reçu (Mbps) | 10,010 | 10,006 |
| Pertes UDP (%) | 0,042 | 0 |
| Gigue (ms) | 0,189 | 0,778 |
| CPU moyen vidéo (%) | 21,8 | 27,6 |
| Livraison MIoT (%) | — | 100 |

Les deux services fonctionnent simultanément sans interruption vidéo détectée. Les 3 600 messages IoT attendus ont été enregistrés.

Le débit vidéo reste pratiquement stable, tandis que la gigue et la consommation CPU augmentent lors de cet essai de coexistence.

## 5. E4 — Différenciation QoS

| Indicateur | Off | Shared | Prio |
|---|---:|---:|---:|
| Limitation (Mbps) | Aucune | 8 | 8 |
| Débit vidéo reçu (Mbps) | 10,006 | 7,474 | 7,654 |
| Pertes MPEG-TS estimées (%) | 0,002 | 6,293 | 5,700 |
| Pertes UDP (%) | 0 | 26,488 | 26,503 |
| Gigue (ms) | 0,778 | 0,654 | 0,841 |
| Livraison MIoT (%) | 100 | 100 | 100 |
| Paquets rejetés par tc | — | 32 587 | 30 117 |
| Rejets dans la file prioritaire | — | — | 0 |

La limitation à 8 Mbps provoque une congestion et une dégradation des performances vidéo.

En mode prio, la classe prioritaire MIoT transmet 7 414 paquets sans rejet, tandis que les rejets sont concentrés dans la classe non prioritaire.

La différenciation du trafic est donc fonctionnelle. Toutefois, aucune amélioration du taux de livraison MQTT n'est démontrée, celui-ci étant déjà de 100 % en mode shared.

## 6. Limites expérimentales

- Une seule répétition valide par scénario sur la VM d'intégration.
- Réseau d'accès 5G simulé, sans interface radio réelle.
- Différenciation effective réalisée par Linux tc, et non par une allocation dynamique des ressources radio 5G.
- Délais de livraison MQTT et retransmissions non évalués.
- Instabilités ponctuelles des sessions UERANSIM.
- Essais perturbés par des problèmes de connectivité ou d'authentification exclus de la comparaison finale.
- Phases vidéo FFmpeg et iPerf3 réalisées successivement.

## 7. Conclusion

Les expériences démontrent la faisabilité de l'intégration des services MIoT et eMBB dans une architecture 5G simulée et supervisée.

L'environnement permet la transmission simultanée des données IoT et des flux vidéo, leur supervision et l'application de politiques de différenciation QoS.

Des répétitions supplémentaires et une analyse des délais de livraison sont nécessaires pour consolider les conclusions sur les performances et la priorisation.

## 8. Sources des résultats

- `resultats_E1.csv`
- `resultats_E2.csv`
- `resultats_E3.csv`
- `resultats_E4.csv`
- Statistiques tc des essais shared et prio.
- Résultats bruts FFmpeg, iPerf3 et PostgreSQL.
