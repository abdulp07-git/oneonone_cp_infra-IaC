output "secret_id" {
  value = data.azurerm_key_vault_certificate.ssl_cert.secret_id
}

output "cert" {
  value = data.azurerm_key_vault_certificate.ssl_cert.certificate_data_base64
}