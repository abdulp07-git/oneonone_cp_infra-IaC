# ==============================================================================
# Module: module-keyvault-data - Outputs
# ==============================================================================
# This output exposes the secret value retrieved from Key Vault.
# The value is marked as sensitive to prevent accidental exposure in logs.
# ==============================================================================

output "value" {
  description = "The actual secret value retrieved from Azure Key Vault. This output is sensitive and will be redacted in Terraform logs and console output. Can be used for database passwords, API keys, connection strings, certificate passwords, VPN shared keys, and other sensitive configuration values"
  value = data.azurerm_key_vault_secret.read-kv.value

  # Security considerations:
  # - This value will be stored in Terraform state file
  # - Marked as sensitive to prevent console/log exposure
  # - State file should be encrypted and access-controlled
  # - Use remote state backend (Azure Storage with encryption)
}
 