#!/usr/bin/env bash
set -Eeuo pipefail

# ==========================================================
# 5G-REEFERGUARD - Initialisation du depot GitHub
# Windows + Git Bash + GitHub CLI
# ==========================================================

REPO="5G-REEFERGUARD"
DESCRIPTION="Deploiement et evaluation d'un reseau 5G prive pour la supervision d'un terminal portuaire frigorifique."

echo
echo "=========================================="
echo "       5G-REEFERGUARD - GITHUB SETUP"
echo "=========================================="
echo

# 1. Verifier les outils
for cmd in git gh; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERREUR : $cmd n'est pas installe."
        exit 1
    fi
done

# 2. Verifier la connexion GitHub
if ! gh auth status >/dev/null 2>&1; then
    echo "Connecte-toi d'abord avec : gh auth login"
    exit 1
fi

OWNER=$(gh api user --jq '.login')

echo "Compte GitHub : $OWNER"
echo "Depot a creer : $REPO"
echo

# 3. Verifier que le dossier local n'existe pas
if [[ -e "$REPO" ]]; then
    echo "ERREUR : le dossier $REPO existe deja."
    echo "Choisis un autre emplacement ou verifie son contenu."
    exit 1
fi

# 4. Verifier que le depot distant n'existe pas deja
if gh repo view "$OWNER/$REPO" >/dev/null 2>&1; then
    echo "ERREUR : le depot GitHub $OWNER/$REPO existe deja."
    exit 1
fi

# 5. Creer l'arborescence
mkdir -p "$REPO"
cd "$REPO"

mkdir -p \
    docs \
    infrastructure/terraform \
    infrastructure/ansible \
    5g-network/open5gs \
    5g-network/ueransim \
    applications/iot \
    applications/backend \
    applications/video \
    kubernetes/deployments \
    kubernetes/services \
    monitoring/prometheus \
    monitoring/grafana \
    experiments/scripts \
    experiments/results \
    experiments/reports

# Garder les dossiers vides dans Git
find . -type d -empty -exec touch {}/.gitkeep \;

# 6. Creer README.md
cat > README.md <<'EOF'
# 5G-REEFERGUARD

## Présentation

5G-REEFERGUARD est un projet de déploiement et d'évaluation
d'un réseau 5G privé Standalone (SA), entièrement virtualisé,
inspiré des besoins d'un terminal portuaire frigorifique.

Le projet étudie la coexistence de deux services :

- **MIoT** : supervision de conteneurs frigorifiques simulés
  à travers des capteurs connectés.
- **eMBB** : transmission de flux vidéo pour la supervision
  des zones de stockage et de manutention.

## Objectifs

- Déployer un cœur 5G SA avec Open5GS.
- Émuler le réseau d'accès et les terminaux avec UERANSIM.
- Mettre en place des services IoT et vidéo.
- Orchestrer les applications avec Kubernetes et Minikube.
- Étudier la différenciation des services.
- Mesurer et comparer les performances QoS.

## Architecture technique

| Composant | Technologies |
|---|---|
| Infrastructure | VirtualBox, Terraform, Ansible |
| Conteneurisation | Docker |
| Orchestration | Kubernetes, Minikube |
| Cœur 5G | Open5GS |
| Accès 5G simulé | UERANSIM |
| Communication IoT | Mosquitto MQTT |
| Backend | Python, FastAPI |
| Base de données | PostgreSQL |
| Vidéo | FFmpeg |
| Monitoring | Prometheus, Grafana |
| Tests réseau | iPerf3, Linux Traffic Control |
| Versionnement | Git, GitHub |

## Structure du dépôt

- `docs/` : documentation et architecture.
- `infrastructure/` : Terraform et Ansible.
- `5g-network/` : configurations Open5GS et UERANSIM.
- `applications/` : services IoT, backend et vidéo.
- `kubernetes/` : manifestes Kubernetes.
- `monitoring/` : configurations Prometheus et Grafana.
- `experiments/` : scripts, résultats et rapports de tests.

## Scénarios expérimentaux

| Scénario | Description |
|---|---|
| E1 | Trafic IoT uniquement |
| E2 | Trafic vidéo uniquement |
| E3 | Coexistence IoT et vidéo sans différenciation |
| E4 | Coexistence avec différenciation des services |

## Environnement

Le projet est réalisé dans un laboratoire virtualisé.
Les résultats obtenus représentent les limites et les performances
de cet environnement de simulation ; ils ne constituent pas
une mesure d'un réseau 5G physique.

## Collaboration

Consulter [CONTRIBUTING.md](CONTRIBUTING.md) avant toute contribution.
EOF

# 7. Creer .gitignore
cat > .gitignore <<'EOF'
# Secrets et variables locales
.env
.env.*
!.env.example
*.pem
*.key
secrets/

# Python
__pycache__/
*.py[cod]
.venv/
venv/

# Terraform
.terraform/
*.tfstate
*.tfstate.*
*.tfvars
crash.log
override.tf
override.tf.json

# Kubernetes / logs
*.log

# Systeme et editeurs
.DS_Store
Thumbs.db
.vscode/
.idea/
EOF

# 8. Creer CONTRIBUTING.md
cat > CONTRIBUTING.md <<'EOF'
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
EOF

# 9. Initialiser Git
git init
git branch -M main

git add .
git commit -m "Structure initiale du projet 5G"

# 10. Creer le depot public et envoyer le premier commit
echo
echo "Creation du depot public sur GitHub..."

gh repo create "$REPO" \
    --public \
    --description "$DESCRIPTION" \
    --source=. \
    --remote=origin \
    --push

# 11. Afficher le resultat
echo
echo "=========================================="
echo "       CREATION TERMINEE"
echo "=========================================="
echo
echo "Depot : https://github.com/$OWNER/$REPO"
echo "Branche principale : main"
echo "Visibilite : PUBLIC"
echo
echo "Ouverture du depot dans le navigateur..."

gh repo view "$OWNER/$REPO" --web

