## Organisation du travail

Le projet est découpé en six parties : une partie déjà réalisée et cinq parties correspondant aux travaux
restants. Chaque membre est responsable de sa partie, tout en collaborant avec les autres pour garantir la
cohérence de l'ensemble.

Le dossier [`repartition_des_taches/`](repartition_des_taches/) décrit, pour chaque partie, les objectifs,
les tâches, les livrables et les critères de validation.

### Répartition des responsabilités

| Fichier | Domaine | Responsabilité |
|---|---|---|
| `partie1_deja_realise.md` | Infrastructure initiale | Travaux déjà réalisés |
| `partie2.md` | Open5GS | Déploiement du cœur 5G SA |
| `partie3.md` | UERANSIM | Simulation du gNodeB et des UE |
| `partie4.md` | MIoT | Simulation des conteneurs frigorifiques et backend MQTT |
| `partie5.md` | eMBB | Génération et transmission des flux vidéo |
| `partie6.md` | Intégration et QoS | Kubernetes, supervision et évaluation des performances |

La partie 1 est un historique des travaux terminés : elle ne doit pas être attribuée comme une nouvelle tâche.

### Branches

**Branches de partie** : chaque membre travaille sur la branche dédiée à sa partie.

| Partie | Branche |
|---|---|
| 2 | `feature/partie2-open5gs-core` |
| 3 | `feature/ueransim` |
| 4 | `feature/miot` |
| 5 | `feature/embb-video` |
| 6 | `feature/integration` |

**Branches de correction** : pour une correction ponctuelle, on crée une branche courte à partir de `main`,
nommée selon son objet :

| Préfixe | Usage | Exemple |
|---|---|---|
| `fix/` | Correction d'un défaut | `fix/partie5-check-path` |
| `docs/` | Documentation seule | `docs/partie2-mise-en-forme` |
| `chore/` | Nettoyage, organisation du dépôt | `chore/nettoyage-experiments` |

La branche `main` ne contient que des versions validées et intégrées.

---

## Règles à respecter

1. Ne jamais modifier directement la branche `main`.
2. Travailler sur sa branche de partie, ou sur une branche de correction.
3. Récupérer les dernières modifications de `main` avant de commencer (`git switch main && git pull`).
4. Respecter les choix techniques et les configurations déjà définis dans le projet.
5. Informer les autres membres avant de modifier un élément utilisé par plusieurs parties.
6. Ne pas modifier ni supprimer le travail d'un autre membre sans concertation : le prévenir dans la pull request.
7. Tester son travail avant de l'envoyer sur GitHub, et joindre la preuve du test à la pull request.
8. Écrire des messages de commit clairs : `type(partie): description` (par exemple `fix(partie3): ...`).
9. Demander l'intégration dans `main` par une pull request, fusionnée avec « Create a merge commit ».
10. Supprimer la branche de correction **après** la fusion de sa pull request, sur GitHub comme en local.

---

## Cohérence du projet

Tous les membres respectent les mêmes paramètres :

- les adresses IP et les paramètres du réseau 5G (voir `docs/adressage-routage.md`) ;
- les ports des différents services ;
- les noms des services et les formats des données échangées ;
- les topics MQTT des données IoT.

Toute modification de ces éléments est communiquée aux membres concernés.

---

## Essais et résultats

- Les résultats d'essais retenus sont versionnés dans `experiments/`, avec leurs paramètres. Les sorties
  brutes régénérables (par exemple `experiments/E0/runs/`) ne le sont pas.
- Les journaux d'exécution (`*.log`) sont exclus du dépôt, sauf dans `experiments/`, où ils servent de preuves.
- Les playbooks Ansible se lancent depuis `infrastructure/ansible/`, pour que `ansible.cfg` soit pris en compte.
- Sur un hôte Windows, VirtualBox doit utiliser VT-x (Hyper-V et la sécurité basée sur la virtualisation
  désactivés). Sinon, la VM se fige sous charge et les mesures ne sont pas valables.

---

## Sécurité

Ne jamais envoyer sur GitHub :

- des mots de passe ou des clés privées ;
- des jetons d'accès ;
- des fichiers `.env` contenant des secrets ;
- des fichiers contenant des informations sensibles.

Les clés des UE présentes dans `5g-network/ueransim/config/` sont les valeurs de test publiques des exemples
d'UERANSIM et d'Open5GS, utilisées uniquement dans le laboratoire. Ce ne sont pas des secrets.
