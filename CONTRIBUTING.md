# Guide de contribution

## Organisation du travail

Chaque membre travaille sur la partie qui lui a été attribuée. Consultez les fichiers du dossier `repartition_des_taches/` pour connaître les tâches à réaliser.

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
