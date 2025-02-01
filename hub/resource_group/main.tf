resource "azurerm_resource_group" "hub_rg" {
  name     = var.hub_rg
  location = var.location
}
