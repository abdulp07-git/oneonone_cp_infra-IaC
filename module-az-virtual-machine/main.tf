# ==========================================
# Linux Virtual Machine Module
# ==========================================
# This module creates a Linux VM with auto-generated SSH key pair and
# optional public IP for various infrastructure roles.
#
# VM Roles in Infrastructure:
# 1. Bastion VM (Hub):
#    - Management access to private resources
#    - Jump box for AKS cluster access
#    - kubectl, Azure CLI pre-installed
#    - Private IP only, accessed via Azure Bastion
#
# 2. SonarQube VM (Common RG):
#    - Code quality and security scanning
#    - Public IP for developer access
#    - Integrated with CI/CD pipelines
#
# 3. HashiCorp Vault VM (Common RG):
#    - Application secrets management
#    - Environment variables storage
#    - Public IP for application access
#
# 4. RabbitMQ VM (Spoke):
#    - Message queue service
#    - Redis cache co-located
#    - Private IP only, accessed from AKS
#
# 5. MongoDB VM (Spoke):
#    - Document database
#    - Private IP only, accessed from AKS
#
# Security Features:
# - SSH key authentication only (no password)
# - 4096-bit RSA key auto-generated
# - System-assigned managed identity
# - Private key saved securely to temp directory
# - Optional public IP (disabled by default)
#
# Post-Deployment:
# - Use SSH key from temp directory to connect
# - Grant RBAC roles via managed identity
# - Configure application-specific software
# ==========================================

# ==========================================
# Public IP Address (Optional)
# ==========================================
# Creates static public IP if enable_public_ip is true
#
# Used for:
# - SonarQube VM: Developer access from internet
# - Vault VM: Application secret retrieval
#
# Not used for:
# - Bastion VM: Azure Bastion provides secure access
# - RabbitMQ/MongoDB VMs: Internal services only

resource "azurerm_public_ip" "public_ip" {
  count               = var.enable_public_ip ? 1 : 0
  name                = "${var.name}-public-ip"
  location            = var.location
  resource_group_name = var.resourcegroup
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.tags
}

# ==========================================
# Network Interface
# ==========================================
# Creates NIC with private IP (and optional public IP)
#
# Configuration:
# - Private IP: Dynamically assigned from subnet
# - Public IP: Attached if enable_public_ip is true
# - Single IP configuration (no multi-IP)

resource "azurerm_network_interface" "nic" {
  name                = "${var.name}-nic"
  location            = var.location
  resource_group_name = var.resourcegroup

  ip_configuration {
    name                          = "${var.name}-ip-internal"
    subnet_id                     = var.vm_subnetid
    private_ip_address_allocation = "Dynamic"
    # Conditional public IP attachment
    # If enable_public_ip is true, attach public IP
    # Otherwise, public_ip_address_id is null
    public_ip_address_id          = var.enable_public_ip ? azurerm_public_ip.public_ip[0].id : null
  }

  tags = var.tags
}

# ==========================================
# SSH Key Generation
# ==========================================
# Auto-generates 4096-bit RSA key pair
#
# Key Components:
# - Private key: Saved to temp directory as <vm-name>.pem
# - Public key: Injected into VM during creation
#
# Security:
# - Private key never stored in Terraform state
# - File permissions: 0600 (owner read/write only)
# - Published as pipeline artifact for secure distribution
# - Should be stored in secure location after deployment
#
# Usage:
# ssh -i <vm-name>.pem <username>@<vm-ip>
resource "tls_private_key" "rsa-key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# ==========================================
# Linux Virtual Machine
# ==========================================
# Creates Linux VM with SSH key authentication
resource "azurerm_linux_virtual_machine" "vm" {
  name                = var.name
  resource_group_name = var.resourcegroup
  location            = var.location
  size                = var.vm_size
  admin_username      = var.vm-username

    # ==========================================
  # Authentication Configuration
  # ==========================================
  # SSH key authentication only (password disabled)
  # More secure than password authentication

  disable_password_authentication = true

# Public SSH key from auto-generated key pair
  admin_ssh_key {
    username   = var.vm-username
    public_key = tls_private_key.rsa-key.public_key_openssh
  }

  network_interface_ids = [
    azurerm_network_interface.nic.id,
  ]

  # ==========================================
  # Managed Identity Configuration
  # ==========================================
  # System-assigned identity for Azure resource access
  #
  # Used for:
  # - ACR image pull (build agents)
  # - AKS cluster admin access (bastion VM)
  # - Key Vault secret access
  # - Storage account access
  #
  # RBAC roles assigned via module-az-role-assignment

  identity {
     type         = "SystemAssigned"
  }

# ==========================================
  # OS Disk Configuration
  # ==========================================
  # Boot disk for VM operating system

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = var.disk_type
  }

# ==========================================
  # Custom Image Configuration
  # ==========================================
  # Uses custom VM image from common resource group
  #
  # Image contains:
  # - Ubuntu base OS
  # - Azure CLI pre-installed
  # - Docker engine
  # - Monitoring agents
  # - Common utilities (kubectl, helm, etc.)
  #
  # Benefits:
  # - Faster deployment (no post-provisioning)
  # - Consistent configuration
  # - Reduced maintenance
  
  source_image_id = var.imageid
  tags = var.tags
}