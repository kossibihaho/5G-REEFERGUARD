# Résultats des tests MIoT (partie 4)

Machine : VM Ubuntu 24.04, 6 processeurs, PostgreSQL 16, Mosquitto 2.0.18, broker et agents sur la même machine (localhost).
Chaque agent envoie 200 messages, un toutes les 0,05 s (20 messages par seconde).
Le taux de livraison = messages enregistrés / messages envoyés.

Les logs bruts (`logs_agent_*.txt`) et les sorties de tests sont conservés sur la VM, et ne sont pas publiés dans le dépôt.

## Tests de charge

| Test | Agents | Messages envoyés | Messages enregistrés | Taux | Remarque |
|---|---|---|---|---|---|
| Avant correction | 100 | 20 000 | 12 636 | 63 % | Un commit par message, Mosquitto jette des messages |
| Écriture par lots (sans session persistante) | 100 | 20 000 | 12 433 | 62 % | Déconnexion du backend pendant le test |
| U | 50 | 10 000 | 9 938 | 99,4 % | |
| V | 75 | 15 000 | 15 000 | 100 % | |
| X | 90 | 18 000 | 3 148 | 17 % | Charge VM à 35 : résultat non fiable, remplacé par l’essai E1 |
| **Après correction** | **100** | **20 000** | **20 000** | **100 %** | Lots, session persistante, file Mosquitto à 100 000 |

## Corrections apportées au backend

- Un message invalide est ignoré, sans bloquer la réception ni créer de fausse alerte « terminal silencieux ».
- Réabonnement à chaque connexion, après redémarrage du broker.
- Écriture par lots : un seul `INSERT` par lot de 200 messages.
- Session persistante (`clean_session=False`) : le broker garde les messages pendant une coupure du backend.
- File d'attente Mosquitto : `max_queued_messages 100000` (dans le playbook Ansible).

## Limites

- Les tests de ce document sont faits en localhost, sur une seule VM : broker, backend, base et agents partagent les 6 processeurs.
- Le point de saturation n’a pas été atteint à 100 agents après correction : il dépend du matériel.
- La montée en charge à travers le réseau 5G (UE MIoT, `uesimtun0`) a été faite ensuite dans l’essai E1 (campagne du 19/12) : 10 à 300 agents, 100 % de livraison (`resultats_E1.csv`, `analyse_resultats.md`).
