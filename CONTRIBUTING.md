# Guide de contribution

## Organisation du travail

Chaque membre travaille sur une branche dédiée à sa tâche.

Exemples :
- feature/infrastructure
- feature/5g-network
- feature/iot
- feature/video
- feature/monitoring

## Règles

1. Ne pas travailler directement sur `main`.
2. Créer une branche pour chaque fonctionnalité.
3. Faire des commits avec des messages explicites.
4. Envoyer les modifications sur GitHub.
5. Proposer une Pull Request vers `main`.
6. Vérifier les modifications avant leur intégration.

## Sécurité

Ne jamais envoyer sur GitHub :
- mots de passe ;
- clés privées ;
- jetons d'accès ;
- fichiers `.env` contenant des secrets ;
- états Terraform contenant des informations sensibles.
