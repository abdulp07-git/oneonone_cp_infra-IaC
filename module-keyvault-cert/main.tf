# ==============================================================================
# Module: module-keyvault-cert - Main Configuration
# ==============================================================================
# This file retrieves certificate data from Azure Key Vault using a data source.
# The certificate must already exist in the specified Key Vault.
# 
# Security Note:
# - The identity running Terraform must have "Key Vault Certificate User" or
#   "Key Vault Secrets User" role on the Key Vault
# - Certificates in Key Vault are stored as secrets with metadata
# ==============================================================================

# Data source to retrieve certificate from Azure Key Vault
# This does not create or modify the certificate, only reads it

data "azurerm_key_vault_certificate" "ssl_cert" {
  # Name of the certificate as stored in Key Vault
  name = var.cert_name
  # Resource ID of the Key Vault containing this certificate
  key_vault_id = var.vault_id
}

# The data source retrieves:
# - Certificate data (PFX/PEM format)
# - Certificate metadata (thumbprint, version, expiry)
# - Secret ID (used by services like APIM and App Gateway to reference the cert)