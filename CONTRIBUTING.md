## Organisation du travail

Le projet est organisé en six parties, dont une partie déjà réalisée et cinq parties correspondant aux travaux restants.

Chaque membre est responsable de sa partie, tout en collaborant avec les autres pour garantir la cohérence de l'ensemble du projet.

Consulter le dossier `repartition_des_taches/` pour connaître les objectifs, les tâches, les livrables et les critères de validation de chaque partie.

### Répartition des responsabilités

| Fichier | Domaine | Responsabilité |
|---|---|---|
| `partie1_deja_realise.md` | Infrastructure initiale | Travaux déjà réalisés |
| `partie2.md` | Open5GS | Déploiement du cœur 5G SA |
| `partie3.md` | UERANSIM | Simulation du gNodeB et des UE |
| `partie4.md` | MIoT | Simulation des conteneurs frigorifiques et backend MQTT |
| `partie5.md` | eMBB | Génération et transmission des flux vidéo |
| `partie6.md` | Intégration et QoS | Kubernetes, supervision et évaluation des performances |

La partie 1 constitue un historique des travaux terminés. Elle ne doit pas être attribuée comme une nouvelle tâche.

### Branches recommandées

Chaque membre travaille sur une branche dédiée à sa partie :

- `feature/open5gs`
- `feature/ueransim`
- `feature/miot`
- `feature/embb-video`
- `feature/integration-qos`

La branche `main` contient uniquement les versions validées et intégrées du projet.

---

## Règles à respecter

1. Ne pas modifier directement la branche `main`.
2. Créer une branche personnelle pour travailler sur sa partie.
3. Récupérer les dernières modifications de `main` avant de commencer.
4. Respecter les choix techniques et les configurations déjà définis dans le projet.
5. Informer les autres membres avant de modifier un élément utilisé par plusieurs parties.
6. Ne pas modifier ou supprimer le travail d'un autre membre sans concertation.
7. Tester son travail avant de l'envoyer sur GitHub.
8. Utiliser des messages de commit clairs.
9. Envoyer ses modifications sur GitHub et demander leur intégration dans `main` après vérification.

## Cohérence du projet

Tous les membres doivent respecter les mêmes paramètres de configuration, notamment :
- Les adresses IP et les paramètres du réseau 5G.
- Les ports utilisés par les différents services.
- Les noms des services et les formats des données échangées.
- Les topics MQTT utilisés pour les données IoT.

Toute modification de ces éléments doit être communiquée aux membres concernés.

## Sécurité

Ne jamais envoyer sur GitHub :
- Des mots de passe ou des clés privées.
- Des jetons d'accès.
- Des fichiers `.env` contenant des secrets.
- Des fichiers contenant des informations sensibles.
