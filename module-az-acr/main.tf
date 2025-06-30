resource "azurerm_container_registry" "acr" {
  name                = var.name
  resource_group_name = var.resourcegroup
  location            = var.location
  sku                 = var.sku
  admin_enabled       = false
  zone_redundancy_enabled = false
  public_network_access_enabled = true

tags                    = var.tags
}