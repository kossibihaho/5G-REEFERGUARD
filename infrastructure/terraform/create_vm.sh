
#!/usr/bin/env bash
set -Eeuo pipefail

PASSWORD_FILE=""
VM_CREATED=0

cleanup() {
    local rc=$?
    if [[ -n "${PASSWORD_FILE:-}" ]]; then
        rm -f -- "$PASSWORD_FILE"
    fi
    if (( rc != 0 )); then
        echo "ERREUR : echec du script (code ${rc})." >&2
        if (( VM_CREATED == 1 )); then
            echo "Nettoyage de la VM partielle..." >&2
            "$VBOXMANAGE" controlvm "$VM_NAME" poweroff >/dev/null 2>&1 || true
            "$VBOXMANAGE" unregistervm "$VM_NAME" --delete >/dev/null 2>&1 || echo "ATTENTION : suppression manuelle necessaire : VBoxManage unregistervm \"$VM_NAME\" --delete" >&2
        fi
    fi
    exit "$rc"
}

trap cleanup EXIT

: "${VM_NAME:?VM_NAME manquant}"
: "${VM_CPUS:?VM_CPUS manquant}"
: "${VM_MEMORY:?VM_MEMORY manquant}"
: "${VM_DISK:?VM_DISK manquant}"
: "${VM_USERNAME:?VM_USERNAME manquant}"
: "${VM_HOSTNAME:?VM_HOSTNAME manquant}"
[[ "$VM_HOSTNAME" == *.* ]] || { echo "ERREUR : le nom d'hote doit contenir un domaine (ex : reeferguard-vm01.localdomain)." >&2; exit 1; }
: "${UBUNTU_ISO_URL:?UBUNTU_ISO_URL manquant}"
: "${TF_VAR_vm_password:?Mot de passe vide ou non fourni (variable TF_VAR_vm_password)}"



SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ISO_DIR="$SCRIPT_DIR/images"
mkdir -p "$ISO_DIR"
ISO_FILE="$ISO_DIR/$(basename "$UBUNTU_ISO_URL")"

# Detecter le systeme et VirtualBox
OS_TYPE="$(uname -s)"

if command -v VBoxManage >/dev/null 2>&1; then
    VBOXMANAGE="$(command -v VBoxManage)"
elif command -v VBoxManage.exe >/dev/null 2>&1; then
    VBOXMANAGE="$(command -v VBoxManage.exe)"
else
    echo "ERREUR : VBoxManage est introuvable." >&2
    exit 1
fi

# Recuperer le dossier de stockage VirtualBox
DEFAULT_MACHINE_FOLDER="$("$VBOXMANAGE" list systemproperties | sed -n 's/^[[:space:]]*Default machine folder:[[:space:]]*//p')"

if [[ -z "$DEFAULT_MACHINE_FOLDER" ]]; then
    echo "ERREUR : impossible de recuperer le dossier VirtualBox." >&2
    exit 1
fi

if [[ "$OS_TYPE" == MINGW* || "$OS_TYPE" == MSYS* || "$OS_TYPE" == CYGWIN* ]]; then
    if ! command -v cygpath >/dev/null 2>&1; then
        echo "ERREUR : cygpath est introuvable." >&2
        exit 1
    fi
    VM_BASE_FOLDER="$(cygpath -u "$DEFAULT_MACHINE_FOLDER")"
    VM_BASE_FOLDER_NATIVE="$DEFAULT_MACHINE_FOLDER"
else
    VM_BASE_FOLDER="$DEFAULT_MACHINE_FOLDER"
    VM_BASE_FOLDER_NATIVE="$DEFAULT_MACHINE_FOLDER"
fi

VM_DIR="$VM_BASE_FOLDER/$VM_NAME"
DISK_FILE="$VM_DIR/$VM_NAME.vdi"

if [[ "$OS_TYPE" == MINGW* || "$OS_TYPE" == MSYS* || "$OS_TYPE" == CYGWIN* ]]; then
    VM_DIR_NATIVE="$(cygpath -w "$VM_DIR")"
    DISK_FILE_NATIVE="$(cygpath -w "$DISK_FILE")"
    ISO_FILE_NATIVE="$(cygpath -aw "$ISO_FILE")"
else
    VM_DIR_NATIVE="$VM_DIR"
    DISK_FILE_NATIVE="$DISK_FILE"
    ISO_FILE_NATIVE="$ISO_FILE"
fi

mkdir -p "$ISO_DIR"

echo "======================================"
echo "  5G-REEFERGUARD - Creation de la VM"
echo "======================================"


# Eviter de creer une VM deja existante
if "$VBOXMANAGE" list vms | grep -F "\"$VM_NAME\"" >/dev/null; then
    echo "La VM existe deja. Aucune modification ne sera effectuee."
    exit 1
fi

# Telecharger Ubuntu si necessaire
if [ ! -f "$ISO_FILE" ]; then
    echo "Telechargement de Ubuntu Server 24.04.5..."
    curl -fL --retry 3 "$UBUNTU_ISO_URL" -o "$ISO_FILE.part" && mv "$ISO_FILE.part" "$ISO_FILE"
fi

echo "Verification de l'image ISO..."
EXPECTED_SHA="${UBUNTU_ISO_SHA256:-97f3d7ffb032c3eb3b23d2c8be9cc76e60c2c1f2c0146ba5ba9fe01cafae0fd8}"
ACTUAL_SHA=$(sha256sum "$ISO_FILE" | awk '{print $1}')

if [ "$ACTUAL_SHA" != "$EXPECTED_SHA" ]; then
    echo "ERREUR : La verification SHA256 a echoue."
    rm -f "$ISO_FILE"
    exit 1
fi


# Creer la VM
echo "Creation de la machine virtuelle..."

"$VBOXMANAGE" createvm \
    --basefolder "$VM_BASE_FOLDER_NATIVE" \
    --name "$VM_NAME" \
    --ostype Ubuntu_64 \
    --register
VM_CREATED=1

mkdir -p "$VM_DIR"

# Creer un disque dynamique de 80 Gio
"$VBOXMANAGE" createmedium disk \
    --filename "$DISK_FILE_NATIVE" \
    --size "$VM_DISK" \
    --format VDI \
    --variant Standard

# Configurer la VM
"$VBOXMANAGE" modifyvm "$VM_NAME" \
    --memory "$VM_MEMORY" \
    --cpus "$VM_CPUS" \
    --vram 32 \
    --graphicscontroller vmsvga \
    --accelerate-3d off \
    --nic1 nat \
    --natpf1 "ssh,tcp,,2222,,22" \
    --boot1 dvd \
    --boot2 disk \
    --boot3 none \
    --audio none

# Creer le controleur SATA
"$VBOXMANAGE" storagectl "$VM_NAME" \
    --name "SATA Controller" \
    --add sata \
    --controller IntelAhci

# Attacher le disque
"$VBOXMANAGE" storageattach "$VM_NAME" \
    --storagectl "SATA Controller" \
    --port 0 \
    --device 0 \
    --type hdd \
    --medium "$DISK_FILE_NATIVE"

# Creer le controleur IDE pour le lecteur DVD
"$VBOXMANAGE" storagectl "$VM_NAME" \
    --name "IDE Controller" \
    --add ide

# Attacher l'ISO Ubuntu
"$VBOXMANAGE" storageattach "$VM_NAME" \
    --storagectl "IDE Controller" \
    --port 0 \
    --device 0 \
    --type dvddrive \
    --medium "$ISO_FILE_NATIVE"

# Preparer le mot de passe dans un fichier temporaire
VM_PASSWORD="${TF_VAR_vm_password:?Mot de passe non fourni}"


umask 077
PASSWORD_FILE=$(mktemp)
chmod 600 "$PASSWORD_FILE"
printf '%s' "$VM_PASSWORD" > "$PASSWORD_FILE"
unset VM_PASSWORD

PASSWORD_FILE_NATIVE="$PASSWORD_FILE"
if [[ "$OS_TYPE" == MINGW* || "$OS_TYPE" == MSYS* || "$OS_TYPE" == CYGWIN* ]]; then
    PASSWORD_FILE_NATIVE="$(cygpath -aw "$PASSWORD_FILE")"
fi

# Lancer l'installation automatisee
echo "Preparation de l'installation Ubuntu..."

"$VBOXMANAGE" unattended install "$VM_NAME" \
    --iso="$ISO_FILE_NATIVE" \
    --user="$VM_USERNAME" \
    --user-password-file="$PASSWORD_FILE_NATIVE" \
    --full-user-name="REEFERGUARD Administrator" \
    --hostname="$VM_HOSTNAME" \
    --locale="fr_FR" \
    --country="MA" \
    --time-zone="Africa/Casablanca" \
    --post-install-command="echo XKBMODEL=pc105 > /etc/default/keyboard && echo XKBLAYOUT=fr >> /etc/default/keyboard" \
    --no-install-additions \
    --start-vm="${VM_START_TYPE:-gui}"

echo "======================================"
echo "Installation Ubuntu lancee."
echo "La VM peut prendre plusieurs minutes."
echo "Ne ferme pas VirtualBox pendant l'installation."
echo "======================================"

