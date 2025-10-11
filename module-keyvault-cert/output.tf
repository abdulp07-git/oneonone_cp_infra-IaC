# ==============================================================================
# Module: module-keyvault-cert - Outputs
# ==============================================================================
# These outputs expose certificate details that can be used by other Azure
# resources such as Application Gateway and API Management
# ==============================================================================

output "secret_id" {
  value = data.azurerm_key_vault_certificate.ssl_cert.secret_id
}

  # Used by: 
  # - Application Gateway SSL certificates
  # - APIM custom domain configurations
  # 
  # The versionless ID ensures automatic rotation when certificate is updated

output "cert" {
  value = data.azurerm_key_vault_certificate.ssl_cert.certificate_data_base64
  # Note: This output is sensitive and should be handled carefully
  # Used when direct certificate content is needed instead of Key Vault reference
}