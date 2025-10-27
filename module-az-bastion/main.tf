
# ==========================================
# Azure Bastion Host Resource
# ==========================================
# This module creates an Azure Bastion host that provides secure,
# seamless RDP and SSH connectivity to VMs without exposing them
# to the public internet via public IPs.
#
# Architecture Context:
# Traditional VM Access (Insecure):
# Internet → Public IP on VM → RDP/SSH (3389/22) → VM
# Problems: Exposed to attacks, requires NSG management, public IP costs
#
# Azure Bastion Access (Secure):
# Internet → Bastion Public IP (443 only) → Bastion Host →
# Private VM (no public IP) → RDP/SSH Session
# Benefits: No public IPs on VMs, encrypted, RBAC-controlled
#
# Connection Flow:
# 1. Admin opens Azure Portal
# 2. Navigates to target VM
# 3. Clicks "Connect" → "Bastion"
# 4. Portal opens web-based RDP/SSH client (HTML5)
# 5. Admin enters credentials
# 6. Bastion establishes connection to VM's private IP
# 7. Session proxied through Bastion over SSL
# 8. Admin interacts with VM securely
#
# Network Architecture:
# ┌─────────────────────────────────────────────────────┐
# │                     Internet                         │
# └────────────────────┬────────────────────────────────┘
#                      │ HTTPS (443)
#                      ▼
#              ┌───────────────┐
#              │ Public IP     │
#              │ (Standard/    │
#              │  Static)      │
#              └───────┬───────┘
#                      │
#                      ▼
#         ┌────────────────────────┐
#         │  Azure Bastion Host    │
#         │  (AzureBastionSubnet)  │
#         └────────┬───────────────┘
#                  │ RDP/SSH over private network
#                  ▼
#    ┌─────────────────────────────────┐
#    │         Hub VNet                │
#    │  ┌──────────┐    ┌──────────┐  │
#    │  │ Mgmt VM  │    │  AKS VM  │  │
#    │  │(Private) │    │(Private) │  │
#    │  └──────────┘    └──────────┘  │
#    └─────────────────────────────────┘
#                  │ VNet Peering
#                  ▼
#    ┌─────────────────────────────────┐
#    │        Spoke VNets              │
#    │  ┌──────────┐    ┌──────────┐  │
#    │  │ Dev VMs  │    │ Prod VMs │  │
#    │  └──────────┘    └──────────┘  │
#    └─────────────────────────────────┘
#
# Bastion can connect to VMs in:
# - Same VNet (hub)
# - Peered VNets (spokes)
# - VPN-connected networks (if configured)
#
# Bastion Features Used:
# - copy_paste_enabled: Allow copy/paste between local and VM
# - file_copy_enabled: Upload/download files (Standard SKU)
# - tunneling_enabled: Native client support (Standard SKU)
#
# Standard SKU Advanced Features:
# 1. File Transfer:
#    Upload/download files during RDP session
#    Up to 4GB per session
#
# 2. Native Client (Tunneling):
#    Connect using native RDP/SSH clients:
#    ```
#    az network bastion tunnel --name <bastion> \
#      --resource-group <rg> --target-resource-id <vm-id> \
#      --resource-port 22 --port 50022
#    
#    ssh -p 50022 user@localhost
#    ```
#
# 3. IP-based Connection:
#    Connect to any IP in VNet/peered VNets
#    Not just Azure VMs (e.g., on-premises via VPN)
#
# Security Considerations:
# - All traffic encrypted over SSL/TLS
# - No public IPs on VMs reduces attack surface
# - Integrated with Azure RBAC
# - Supports MFA for VM access
# - Session recording available (compliance)
# - Audit logs in Azure Monitor
# - No inbound ports open on VMs (NSG simplified)
#
# Cost Optimization:
# - Single Bastion in hub serves all environments
# - VMs don't need public IPs (cost savings)
# - Centralized management (lower operational cost)
# - Pay per deployed hour (~$5/hour for Standard)
# ==========================================


resource "azurerm_bastion_host" "bastion" {
  name                = "${var.name}-host"
  location            = var.location
  resource_group_name = var.resourcegroup
  sku                 = var.sku

  # ==========================================
  # Feature Flags (Standard SKU)
  # ==========================================
  # Copy/Paste: Allow clipboard operations
  # Essential for productivity (copy commands, paste outputs)
  copy_paste_enabled  = true
  # File Copy: Upload/download files during session
  # Requires: Standard SKU
  # Use cases: Deploy scripts, download logs, transfer configs
  file_copy_enabled   = true
  # Tunneling: Native SSH/RDP client support
  # Requires: Standard SKU
  # Allows: az network bastion tunnel command
  # Benefits: Use favorite SSH/RDP clients, automation support
  tunneling_enabled   = true

   # ==========================================
  # IP Configuration
  # ==========================================
  # Associates public IP with Bastion frontend
  # Bastion uses this IP for:
  # - Accepting inbound connections from internet (443)
  # - Outbound connections to VMs (3389/22)
  #
  # Configuration name: Used in Azure Portal and diagnostics
  ip_configuration {
    name                 = "${var.name}-ip-config"
    subnet_id            = var.bastion_subnetid
    public_ip_address_id = var.publicip
  }

  tags = var.tags
}
