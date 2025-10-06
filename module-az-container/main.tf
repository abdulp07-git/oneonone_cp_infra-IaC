resource "azurerm_storage_container" "main" {
  name = var.name
  storage_account_id = var.storage-account-id
  container_access_type = "blob"
}