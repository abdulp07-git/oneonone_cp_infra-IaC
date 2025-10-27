# ==============================================================================
# Module: module-keyvault-data
# Purpose: Retrieve secrets from Azure Key Vault
# ==============================================================================
# This module is used to fetch sensitive data/secrets stored in Azure Key Vault.
# These secrets are typically used for:
# - Database credentials (usernames, passwords)
# - API keys and connection strings
# - Shared keys for VPN connections
# - Certificate passwords
# - Any other sensitive configuration data
# ==============================================================================

variable "secret_name" {
  type    = string
  default = ""
  # Examples from your infrastructure:
  # - "dev-db-admin-user" - PostgreSQL admin username for dev environment
  # - "dev-db-admin-password" - PostgreSQL admin password for dev environment
  # - "ssl-password" - Password for SSL/TLS certificate PFX files
  # - "jc-s2s-vpn-psk" - Pre-shared key for site-to-site VPN connection
}

variable "keyvault_id" {
  type    = string
  default = ""
}