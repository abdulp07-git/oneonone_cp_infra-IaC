# ==========================================
# PostgreSQL Flexible Server Configuration Variables
# ==========================================
# This module creates an Azure PostgreSQL Flexible Server with:
# - VNet integration via delegated subnet
# - Private DNS zone for name resolution
# - Automatic backups with retention
# - High availability options (configurable via zone)
# - Private-only access (public network disabled)
#
# Usage in Spoke Architecture:
# - Deployed in each spoke environment (dev, uat)
# - Dedicated database server per environment
# - Accessed by AKS applications via private network
# - DNS zone linked to hub for management access
#
# Security Model:
# - No public internet access
# - VNet-integrated via delegated subnet
# - Private DNS ensures internal resolution only
# - Authentication via username/password (stored in Key Vault)
# - Network isolation from other environments
# ==========================================

variable "name" {
  description = <<-EOT
    Base name for PostgreSQL resources.
    
    Used to construct:
    - Server name: <name>-postgresql
    - Private DNS zone: <name>.postgres.database.azure.com
    - DNS link: <name>-postgresql-dns-link
    
    Example: "jc-dev-app" creates "jc-dev-app-postgresql"
  EOT
  type    = string
  default = ""
}

variable "location" {
  description = "Azure region for PostgreSQL deployment. Should match spoke resource group location"
  type    = string
  default = ""
}

variable "resourcegroup" {
  description = "Spoke resource group name where PostgreSQL server will be deployed"
  type    = string
  default = ""
}

variable "vnetid" {
  description = <<-EOT
    Virtual Network resource ID where PostgreSQL will be integrated.
    
    The VNet must contain:
    - A delegated subnet for PostgreSQL (specified in subnetid)
    - Sufficient IP address space for database instances
    
    Private DNS zone will be linked to this VNet for name resolution.
  EOT
  type    = string
  default = ""
}

variable "dbversion" {
  description = <<-EOT
    PostgreSQL major version.
    
    Supported versions: 11, 12, 13, 14, 15, 16
    
    Recommended: 14 or higher for latest features and performance
    
    Note: Version upgrades require database migration (not in-place)
  EOT
  type    = string
  default = ""
}

variable "subnetid" {
  description = <<-EOT
    Delegated subnet ID for PostgreSQL Flexible Server.
    
    Critical Requirements:
    - Subnet must be delegated to "Microsoft.DBforPostgreSQL/flexibleServers"
    - No other resources can exist in this subnet
    - Minimum /28 subnet (16 addresses) for single server
    - Recommended /27 or larger for high availability
    
    The delegation allows Azure to:
    - Manage network interfaces in the subnet
    - Configure private IP addressing
    - Handle failover for high availability
    
    Subnet delegation configured in module-az-subnet vars.tf
  EOT
  type    = string
  default = ""
}

variable "storagesize" {
  description = <<-EOT
    Storage size in MB for the database server.
    
    Valid range:
    - Minimum: 32768 MB (32 GB)
    - Maximum: 16777216 MB (16 TB)
    
    Storage features:
    - Auto-grows if enabled (not configured in this module)
    - IOPS scales with storage size
    - Backup storage included at no extra cost
    
    Sizing guidance:
    - Dev/Test: 32768 MB (32 GB)
    - Small production: 65536 MB (64 GB)
    - Medium production: 131072 MB (128 GB)
    - Large production: 262144+ MB (256+ GB)
  EOT
  type    = string
  default = ""
}

variable "zone" {
  description = <<-EOT
    Availability zone for the PostgreSQL server deployment.
    
    Options: "1", "2", "3" or "" (no zone preference)
    
    Zone deployment provides:
    - Protection from datacenter-level failures
    - Can enable zone-redundant high availability (requires Premium SKU)
    - Lower latency to co-located compute resources
    
    Best practice: Deploy in same zone as AKS node pool for optimal performance
    
    Example: "2" deploys server in availability zone 2
  EOT
  type    = string
  default = ""
}

variable "adminusername" {
  description = <<-EOT
    Administrator username for PostgreSQL server.
    
    Requirements:
    - Cannot be 'azure_superuser', 'admin', 'administrator', 'root', 'guest', or 'public'
    - Must be 1-63 characters
    - Must start with a letter
    - Can contain letters, numbers, and underscores
    
    Security best practice:
    - Retrieve from Azure Key Vault (not hardcoded)
    - Use unique admin name per environment
    - Rotate credentials regularly
    
    Example module usage:
    module "postgres_db_username" {
      source      = "../module-keyvault-data"
      secret_name = "dev-db-admin-user"
      keyvault_id = "<key-vault-id>"
    }
  EOT
  type    = string
  default = ""
}

variable "adminpassword" {
  description = <<-EOT
    Administrator password for PostgreSQL server.
    
    Requirements:
    - Minimum 8 characters
    - Maximum 128 characters
    - Must contain characters from three categories:
      * Uppercase letters
      * Lowercase letters
      * Numbers
      * Special characters (!@#$%^&*()_+-=[]{}|;:,.<>?)
    
    Security best practice:
    - MUST retrieve from Azure Key Vault
    - NEVER hardcode in Terraform files or version control
    - Use strong, randomly generated passwords
    - Rotate regularly (every 90 days recommended)
    
    Example module usage:
    module "postgres_db_password" {
      source      = "../module-keyvault-data"
      secret_name = "dev-db-admin-password"
      keyvault_id = "<key-vault-id>"
    }
  EOT
  type    = string
  default = ""
}

variable "sku_name" {
  description = <<-EOT
    SKU (compute tier) for the PostgreSQL server.
    
    Format: <tier>_<family>_<cores>
    
    Tiers:
    - B (Burstable): Dev/test workloads, cost-optimized
      * B_Standard_B1ms: 1 vCore, 2 GiB RAM
      * B_Standard_B2s: 2 vCores, 4 GiB RAM
    
    - GP (General Purpose): Balanced compute and memory, most workloads
      * GP_Standard_D2s_v3: 2 vCores, 8 GiB RAM
      * GP_Standard_D4s_v3: 4 vCores, 16 GiB RAM
      * GP_Standard_D8s_v3: 8 vCores, 32 GiB RAM
    
    - MO (Memory Optimized): Memory-intensive workloads
      * MO_Standard_E2s_v3: 2 vCores, 16 GiB RAM
      * MO_Standard_E4s_v3: 4 vCores, 32 GiB RAM
    
    Recommended:
    - Dev/Test: B_Standard_B2s
    - Small production: GP_Standard_D2s_v3
    - Medium production: GP_Standard_D4s_v3
    - Large production: GP_Standard_D8s_v3 or higher
  EOT
  type    = string
  default = ""
}

variable "tags" {
  description = "Map of tags for resource organization, cost tracking, and governance"
  type        = map(string)
  default     = {}
}

variable "sku" {
  description = <<-EOT
    Legacy SKU parameter (not used in current implementation).
    
    Note: Use sku_name instead for PostgreSQL Flexible Server.
    This variable is kept for backward compatibility but is not referenced.
  EOT
  type    = string
  default = ""
}