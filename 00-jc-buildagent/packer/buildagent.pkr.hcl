packer {
  required_plugins {
    azure = {
      source  = "github.com/hashicorp/azure"
      version = "~> 2.0"
    }
  }
}

variable "client_id" {
  type        = string
  default     = ""
}

variable "client_secret" {
  type        = string
  default     = ""
}

variable "subscription_id" {
  type        = string
  default     = ""
}

variable "tenant_id" {
  type        = string
  default     = ""
}

variable "vm_size" {
  type        = string
  default     = ""
}

variable "rg" {
  type        = string
  default     = ""
}

variable "imgname" {
  type        = string
  default     = ""
}

source "azure-arm" "buildagent" {
  azure_tags = {
    owner = "Enfin"
  }
  
  client_id                         = var.client_id
  client_secret                     = var.client_secret
  image_offer                       = "0001-com-ubuntu-server-jammy"
  image_publisher                   = "canonical"
  image_sku                         = "22_04-lts"
  location                          = "centralindia"
  managed_image_name                = var.imgname
  managed_image_resource_group_name = var.rg
  os_type                           = "Linux"
  subscription_id                   = var.subscription_id
  tenant_id                         = var.tenant_id
  vm_size                           = var.vm_size

}

build {
  sources = ["source.azure-arm.buildagent"]

  provisioner "shell" {
    scripts = [
      "install.sh",
      "install-az-cli.sh",
      "install-aws-cli.sh",
      "install-kubectl.sh",
      "install-helm.sh",
      "install-terraform.sh",
      "install-gitleaks.sh",
      "install-checkov.sh",
      "install-trivy.sh",
      "install-java.sh",
      "install-docker.sh",
      "python311.sh",
      "cleanup.sh"
    ]
  }
}
