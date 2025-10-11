# ==============================================================================
# Module: module-keyvault-cert
# Purpose: Retrieve SSL/TLS certificates from Azure Key Vault
# ==============================================================================
# This module is used to fetch certificates that are stored in Azure Key Vault.
# These certificates are typically used for:
# - APIM custom domain SSL bindings
# - Application Gateway SSL listeners
# - Any other service requiring SSL/TLS certificates
# ==============================================================================

variable "cert_name" {
  description = "Name of the certificate in Azure Key Vault. This should match the exact certificate name as stored in the Key Vault (e.g., 'STAR-enftbazudev')"
  type        = string
  
  # Example: "STAR-enftbazudev" for wildcard certificate *.enftbazudev.jaspercolin.com
}

variable "vault_id" {
  description = "The resource ID of the Azure Key Vault containing the certificate. Format: /subscriptions/{subscription-id}/resourceGroups/{rg-name}/providers/Microsoft.KeyVault/vaults/{vault-name}"
  type        = string
  
  # Example: "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
}