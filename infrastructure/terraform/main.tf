
terraform {
  required_version = ">= 1.4.0"
}

variable "vm_name" {
  description = "Nom de la machine virtuelle"
  type        = string
  default     = "REEFERGUARD-VM01"
}

variable "vm_cpus" {
  description = "Nombre de processeurs virtuels"
  type        = number
  default     = 4
}

variable "vm_memory" {
  description = "Memoire RAM en Mo"
  type        = number
  default     = 8192
}

variable "vm_disk" {
  description = "Taille du disque virtuel en Mo"
  type        = number
  default     = 81920
}

variable "vm_hostname" {
  description = "Nom d hote Ubuntu"
  type        = string
  default     = "reeferguard-vm01.localdomain"

  validation {
    condition     = can(regex("^[a-z0-9-]+([.][a-z0-9-]+)+$", var.vm_hostname))
    error_message = "Le nom d'hôte doit contenir un domaine, par exemple reeferguard-vm01.localdomain."
  }
}

variable "vm_username" {
  description = "Nom de l'utilisateur Ubuntu"
  type        = string
  default     = "reeferguard"
}

variable "vm_password" {
  description = "Mot de passe du compte Ubuntu"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.vm_password) > 0
    error_message = "Le mot de passe est vide. Lancer unset TF_VAR_vm_password pour que Terraform le demande, ou le saisir sans le laisser vide."
  }
}

variable "ubuntu_iso_url" {
  description = "URL officielle de l'ISO Ubuntu Server"
  type        = string
  default     = "https://releases.ubuntu.com/24.04/ubuntu-24.04.5-live-server-amd64.iso"
}

resource "terraform_data" "reeferguard_vm" {
  lifecycle {
    ignore_changes = all
  }

  input = {
    vm_name = var.vm_name
  }

  provisioner "local-exec" {
    quiet       = true
    command     = "set -o pipefail; bash ./create_vm.sh 2>&1 | tee create_vm.log"
    interpreter = ["bash", "-c"]
    working_dir = path.module

    environment = {
      VM_NAME            = var.vm_name
      VM_CPUS            = tostring(var.vm_cpus)
      VM_MEMORY          = tostring(var.vm_memory)
      VM_DISK            = tostring(var.vm_disk)
      VM_USERNAME        = var.vm_username
      VM_HOSTNAME        = var.vm_hostname
      UBUNTU_ISO_URL     = var.ubuntu_iso_url
      TF_VAR_vm_password = var.vm_password
    }
  }
}

output "vm_name" {
  description = "Nom de la VM VirtualBox"
  value       = var.vm_name
}

output "vm_cpus" {
  value = var.vm_cpus
}

output "vm_memory_gib" {
  value = var.vm_memory / 1024
}

output "vm_disk_gib" {
  value = var.vm_disk / 1024
}

