resource "azurerm_resource_group" "client_rg" {
  name     = var.client_rg
  location = var.location
}
