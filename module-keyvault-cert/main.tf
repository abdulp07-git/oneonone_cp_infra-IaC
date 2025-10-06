data "azurerm_key_vault_certificate" "ssl_cert" {
  name = var.cert_name
  key_vault_id = var.vault_id
}