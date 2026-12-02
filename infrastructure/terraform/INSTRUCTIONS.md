# 5G-REEFERGUARD — Guide de provisionnement de la VM

Ce guide explique comment créer automatiquement une machine virtuelle
Ubuntu Server 24.04.5 avec Terraform et VirtualBox.

Deux environnements sont pris en charge :
- Windows 10/11 avec Git Bash.
- Linux Ubuntu avec Bash.

Dépôt GitHub :
https://github.com/kossibihaho/5G-REEFERGUARD

---

# 1. Caractéristiques de la VM

La configuration Terraform utilise les paramètres suivants par défaut :

| Paramètre | Valeur |
|---|---|
| Nom de la VM | REEFERGUARD-VM01 |
| Système | Ubuntu Server 24.04.5 |
| Processeurs virtuels | 4 vCPU |
| Mémoire RAM | 8192 Mo (8 Go) |
| Disque virtuel | 81920 Mo (80 Go) |
| Type de disque | VDI dynamique |
| Réseau | NAT |
| Utilisateur Ubuntu | reeferguard |
| Nom d'hôte | reeferguard-vm01 |

La VM est créée et configurée automatiquement par le script
`create_vm.sh`, appelé par Terraform.

# 2. Prérequis matériels

Avant de commencer, vérifier que l'ordinateur dispose au minimum
des ressources nécessaires pour accueillir la VM.

Configuration recommandée :
- Processeur prenant en charge la virtualisation matérielle.
- 16 Go de RAM sur l'ordinateur hôte.
- Au moins 100 Go d'espace disque disponible.
- Virtualisation activée dans le BIOS/UEFI.
- Connexion Internet pour télécharger l'image ISO Ubuntu.

# 3. CAS 1 — INSTALLATION SOUS WINDOWS

## 3.1. Installer les logiciels nécessaires

Ouvrir PowerShell en tant qu'utilisateur normal.

Vérifier la disponibilité de WinGet :

```powershell
winget --version
```

Installer Git for Windows :

```powershell
winget install --id Git.Git -e
```

Installer Terraform :

```powershell
winget install --id Hashicorp.Terraform -e
```

Installer Oracle VirtualBox :

```powershell
winget install --id Oracle.VirtualBox -e
```

Après les installations, fermer puis rouvrir le terminal.

## 3.2. Vérifier les installations

Ouvrir Git Bash et exécuter :

```bash
git --version
terraform version
VBoxManage --version
bash --version
cygpath --version
```

Toutes ces commandes doivent être reconnues.

Si `VBoxManage` n'est pas reconnu, vérifier que le dossier
d'installation de VirtualBox est présent dans le PATH Windows :
ls "/c/Program Files/Oracle/VirtualBox/VBoxManage.exe"

Si le fichier existe, VirtualBox est installé, mais son dossier n'est pas dans le PATH
Ajouter VirtualBox au PATH de Git Bash
export PATH="$PATH:/c/Program Files/Oracle/VirtualBox"

VBoxManage --version 

Rendre la modification permanente
echo 'export PATH="$PATH:/c/Program Files/Oracle/VirtualBox"' >> ~/.bashrc
source ~/.bashrc

## 3.3. Cloner le dépôt GitHub

Dans Git Bash :

```bash
git clone https://github.com/kossibihaho/5G-REEFERGUARD.git
```

Accéder au dossier Terraform :

```bash
cd 5G-REEFERGUARD/infrastructure/terraform
```

## 3.4. Configurer le mot de passe Ubuntu

Le mot de passe est fourni au script par une variable d'environnement.
Il ne doit jamais être enregistré dans le dépôt Git.

Exécuter :

```bash
read -s -p "Mot de passe Ubuntu : " TF_VAR_vm_password
echo
export TF_VAR_vm_password
```

Saisir le mot de passe souhaité.

La saisie est masquée dans le terminal.

## 3.5. Initialiser Terraform

```bash
terraform init
```

## 3.6. Vérifier la configuration

```bash
bash -n create_vm.sh
terraform fmt -check
terraform validate
```

Examiner le plan :

```bash
terraform plan
```

## 3.7. Créer la VM

Lancer :

```bash
terraform apply
```

Lire le plan affiché, puis confirmer avec :

```text
yes
```

Le script réalise automatiquement les opérations suivantes :

1. Détection de VirtualBox.
2. Récupération du dossier de stockage des VM.
3. Téléchargement de l'image ISO Ubuntu Server 24.04.5.
4. Vérification de l'intégrité SHA256 de l'image.
5. Création de la machine virtuelle.
6. Création du disque virtuel.
7. Configuration du processeur et de la mémoire.
8. Configuration du réseau en mode NAT.
9. Préparation de l'installation automatisée d'Ubuntu.
10. Démarrage de la VM dans VirtualBox.

L'installation peut prendre plusieurs minutes.

Ne pas fermer la fenêtre VirtualBox pendant l'installation.

## 3.8. Vérifier la VM

Ouvrir VirtualBox et vérifier la présence de :

`REEFERGUARD-VM01`

Après l'installation, utiliser les informations suivantes :

- Utilisateur : `reeferguard`
- Mot de passe : celui défini à l'étape 3.4.

## 3.9. Nettoyer la variable d'environnement

Après le provisionnement :

```bash
unset TF_VAR_vm_password
```

---

# 4. CAS 2 — INSTALLATION SOUS LINUX UBUNTU

## 4.1. Mettre à jour le système

Ouvrir un terminal et exécuter :

```bash
sudo apt update
sudo apt upgrade -y
```

## 4.2. Installer les outils nécessaires

Installer Git, Bash, curl et les utilitaires :

```bash
sudo apt install -y git curl coreutils gawk bash
```

Installer VirtualBox :

```bash
sudo apt install -y virtualbox
```

Vérifier son installation :

```bash
VBoxManage --version
```

Si VirtualBox nécessite un redémarrage pour charger ses modules,
redémarrer l'ordinateur avant de continuer.

## 4.3. Installer Terraform

Installer Terraform avec Snap :

```bash
sudo snap install terraform --classic
```

Vérifier :

```bash
terraform version
```

## 4.4. Cloner le dépôt GitHub

```bash
git clone https://github.com/kossibihaho/5G-REEFERGUARD.git
```

Accéder au dossier Terraform :

```bash
cd 5G-REEFERGUARD/infrastructure/terraform
```

## 4.5. Configurer le mot de passe Ubuntu

Exécuter :

```bash
read -s -p "Mot de passe Ubuntu : " TF_VAR_vm_password
echo
export TF_VAR_vm_password
```

Saisir le mot de passe souhaité.

Ne pas écrire ce mot de passe dans un fichier versionné.

## 4.6. Initialiser Terraform

```bash
terraform init
```

## 4.7. Vérifier la configuration

```bash
bash -n create_vm.sh
terraform fmt -check
terraform validate
```

Examiner le plan :

```bash
terraform plan
```

## 4.8. Créer la VM

```bash
terraform apply
```

Lire le plan affiché et confirmer avec :

```text
yes
```

Le script télécharge et vérifie l'image Ubuntu, crée la VM VirtualBox,
configure ses ressources et lance l'installation automatisée.

L'installation nécessite un environnement graphique compatible,
car le script démarre VirtualBox avec l'option graphique.

Ne pas fermer la fenêtre VirtualBox pendant l'installation.

## 4.9. Vérifier la VM

Ouvrir VirtualBox et vérifier la présence de :

`REEFERGUARD-VM01`

Après l'installation, utiliser :

- Utilisateur : `reeferguard`
- Mot de passe : celui défini à l'étape 4.5.

## 4.10. Nettoyer la variable d'environnement

```bash
unset TF_VAR_vm_password
```

---

# 5. Informations importantes

## 5.1. État Terraform

Chaque membre doit conserver son propre fichier d'état Terraform.

Le fichier `terraform.tfstate` est local et ne doit pas être partagé
ou envoyé sur GitHub.

Il est exclu du dépôt grâce au fichier `.gitignore`.

Ne pas supprimer ce fichier tant que Terraform gère la VM.

## 5.2. Nom de la machine virtuelle

Le nom par défaut est :

`REEFERGUARD-VM01`

Chaque membre provisionne sa VM sur son propre ordinateur.
Si plusieurs VM doivent être créées sur un même ordinateur, il faut
utiliser des noms distincts et des états Terraform séparés.

## 5.3. Protection de la VM

La ressource Terraform utilise `ignore_changes = all`. Les modifications
des paramètres ne provoquent donc pas la recréation de la VM, et un
`terraform destroy` ne supprime pas la VM VirtualBox : la suppression
se fait avec VirtualBox ou `VBoxManage`.

## 5.4. En cas d'erreur

Avant de relancer Terraform :

1. Lire le message d'erreur dans le terminal.
2. Vérifier que VirtualBox est installé et accessible.
3. Vérifier que le nom de VM n'est pas déjà utilisé.
4. Vérifier que le mot de passe a bien été exporté.
5. Vérifier l'espace disque disponible.
6. Vérifier la connexion Internet.

En cas d'échec, le script supprime automatiquement la VM partielle.
Si le message demande une suppression manuelle :

    VBoxManage controlvm "REEFERGUARD-VM01" poweroff
    VBoxManage unregistervm "REEFERGUARD-VM01" --delete

Relancer ensuite `terraform apply` (Terraform recrée la ressource en échec).

Ne pas supprimer manuellement la VM ou le fichier d'état Terraform
sans avoir vérifié la situation.

---

# 6. Résumé des commandes de provisionnement

Après installation des prérequis et clonage du dépôt,
les commandes essentielles sont :

```bash
cd 5G-REEFERGUARD/infrastructure/terraform

read -s -p "Mot de passe Ubuntu : " TF_VAR_vm_password
echo
export TF_VAR_vm_password

terraform init
terraform validate
terraform plan
terraform apply

unset TF_VAR_vm_password
```

Le provisionnement est terminé lorsque la VM est visible dans
VirtualBox et que l'installation Ubuntu est achevée.

---

Projet : 5G-REEFERGUARD
Dépôt : https://github.com/kossibihaho/5G-REEFERGUARD
