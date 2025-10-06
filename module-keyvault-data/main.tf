data "azurerm_key_vault_secret" "read-kv" {
  name         = var.secret_name
  key_vault_id = var.keyvault_id
}

