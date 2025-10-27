# ==============================================================================
# Module: module-keyvault-data - Main Configuration
# ==============================================================================
# This file retrieves secret values from Azure Key Vault using a data source.
# The secret must already exist in the specified Key Vault.
# 
# Security Note:
# - The identity running Terraform must have "Key Vault Secrets User" role
#   or equivalent permissions on the Key Vault
# - Secrets are retrieved at plan/apply time and stored in Terraform state
# - Use appropriate state file encryption and access controls
# 
# Important: Never hardcode sensitive values in Terraform files. Always use
# Key Vault or similar secret management solutions.
# ==============================================================================

# Data source to retrieve secret value from Azure Key Vault
# This does not create or modify the secret, only reads its current value
data "azurerm_key_vault_secret" "read-kv" {
  name         = var.secret_name
  key_vault_id = var.keyvault_id
}

# The data source retrieves:
# - Secret value (the actual sensitive data)
# - Secret metadata (version, content type, tags)
# 
# Note: The secret value will be available in Terraform state, so ensure
# your state file is properly secured (encryption at rest, access controls)
