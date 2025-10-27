# ==========================================
# PostgreSQL Flexible Server Module
# ==========================================
# This module creates an Azure PostgreSQL Flexible Server with private VNet
# integration for secure database access within the spoke environment.
#
# Key Features:
# - VNet-integrated deployment (no public access)
# - Private DNS zone for internal name resolution
# - Automatic daily backups with 7-day retention
# - Zone-based deployment for high availability
# - Delegated subnet for exclusive database use
#
# Architecture Integration:
# - Deployed in dedicated spoke subnet (delegated)
# - Accessed by AKS applications via private network
# - Private DNS zone linked to hub for management access via Bastion
# - Connection strings use private FQDN only
#
# Security Model:
# - Public network access completely disabled
# - Authentication via admin credentials (from Key Vault)
# - Network isolation via VNet integration
# - TLS/SSL enforced for all connections
# - Firewall rules not needed (private-only access)
#
# Access Patterns:
# 1. AKS Pods → Private Network → PostgreSQL private endpoint
# 2. Bastion VM → Hub-Spoke Peering → Private DNS → PostgreSQL
# 3. Applications use: <name>.postgres.database.azure.com:5432
#
# High Availability:
# - Single zone deployment (configurable)
# - Automatic backups for disaster recovery
# - Can enable zone-redundant HA for production (requires config change)
# ==========================================

# ==========================================
# PostgreSQL Flexible Server
# ==========================================
# Creates a managed PostgreSQL server with VNet integration
#
# Network Integration:
# - Deployed in delegated subnet (no other resources allowed)
# - Private IP address automatically assigned
# - Accessible only from within VNet or peered networks
# - Private DNS provides name resolution

resource "azurerm_postgresql_flexible_server" "postgresql" {
  name                   = "${var.name}-postgresql"
  resource_group_name    = var.resourcegroup
  location               = var.location
  version                = var.dbversion
# ==========================================
  # VNet Integration Configuration
  # ==========================================
  # Subnet Delegation:
  # - Subnet must be delegated to Microsoft.DBforPostgreSQL/flexibleServers
  # - Azure manages network interfaces in this subnet
  # - No other resources can coexist in delegated subnet
  #
  # Private DNS:
  # - Resolves <server-name>.postgres.database.azure.com to private IP
  # - Essential for VNet-integrated servers
  # - Created and managed by this module

  delegated_subnet_id    = var.subnetid
  private_dns_zone_id    = azurerm_private_dns_zone.postgres-pvt-dns.id

  # ==========================================
  # Authentication Configuration
  # ==========================================
  # Credentials retrieved from Azure Key Vault
  # Never hardcode credentials in Terraform or version control
  #
  # Usage in applications:
  # Connection string format:
  # postgresql://<adminusername>:<adminpassword>@<name>.postgres.database.azure.com:5432/<database>?sslmode=require

  administrator_login    = var.adminusername
  administrator_password = var.adminpassword

  # ==========================================
  # High Availability Configuration
  # ==========================================
  # Zone deployment for availability:
  # - Protects against datacenter failures
  # - Can be extended to zone-redundant HA
  # - Should match AKS zone for co-location benefits

  zone                   = var.zone
# ==========================================
  # Backup Configuration
  # ==========================================
  # Automatic backups:
  # - Daily full backups
  # - Transaction logs continuously backed up
  # - 7-day retention (configurable 7-35 days)
  # - Geo-redundant backup available for Premium SKU
  #
  # Point-in-time restore:
  # - Restore to any point within retention period
  # - Creates new server from backup

  backup_retention_days  = "7"

  # ==========================================
  # Network Security Configuration
  # ==========================================
  # Public access DISABLED:
  # - Server accessible only via private network
  # - No public IP assigned
  # - No firewall rules needed
  # - All connections must originate from VNet

  public_network_access_enabled = false

  # ==========================================
  # Storage Configuration
  # ==========================================
  # Storage characteristics:
  # - Size specified in MB (minimum 32 GB)
  # - IOPS scales with storage size
  # - Can be increased (not decreased)
  # - Auto-grow can be enabled separately

  storage_mb = var.storagesize
# ==========================================
  # Compute SKU Configuration
  # ==========================================
  # SKU determines:
  # - Number of vCores
  # - Memory allocation
  # - IOPS capabilities
  # - Compute tier (Burstable, General Purpose, Memory Optimized)
  #
  # Examples:
  # - GP_Standard_D4s_v3: 4 vCores, 16 GiB RAM (production)
  # - B_Standard_B2s: 2 vCores, 4 GiB RAM (dev/test)

  sku_name   = var.sku_name

  # ==========================================
  # Dependencies
  # ==========================================
  # Must create DNS link before server creation
  # Ensures name resolution is available when server comes online

  depends_on = [azurerm_private_dns_zone_virtual_network_link.dns-link]
  tags = var.tags
}

# ==========================================
# Private DNS Zone for PostgreSQL
# ==========================================
# Creates private DNS zone for PostgreSQL name resolution
#
# Zone name format: <name>.postgres.database.azure.com
# Example: jc-dev-app.postgres.database.azure.com
#
# Purpose:
# - Resolves PostgreSQL FQDN to private IP address
# - Required for VNet-integrated flexible servers
# - Linked to spoke VNet (and hub VNet for management)
#
# DNS Resolution Flow:
# Application queries: <server>.postgres.database.azure.com
# Private DNS responds: 10.56.32.x (private IP in delegated subnet)
# Connection routed: Within VNet, no internet egress
resource "azurerm_private_dns_zone" "postgres-pvt-dns" {
  name                = "${var.name}.postgres.database.azure.com"
  resource_group_name = var.resourcegroup
}

# ==========================================
# Private DNS Zone VNet Link (Spoke)
# ==========================================
# Links the private DNS zone to the spoke VNet
#
# This enables:
# - Name resolution from AKS pods to PostgreSQL
# - Direct connectivity without public DNS
# - Automatic DNS updates when server changes
#
# Must be created before PostgreSQL server
# Ensures DNS is ready when database becomes available
#
# Multiple VNet links can be created:
# 1. Spoke VNet (this link) - for application access
# 2. Hub VNet (created in spoke-links.tf) - for management access
resource "azurerm_private_dns_zone_virtual_network_link" "dns-link" {
  name                  = "${var.name}-postgresql-dns-link"
  private_dns_zone_name = azurerm_private_dns_zone.postgres-pvt-dns.name
  virtual_network_id    = var.vnetid
  resource_group_name   = var.resourcegroup
  tags = var.tags
}
