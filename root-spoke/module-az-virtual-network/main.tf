resource "azurerm_virtual_network" "vnet" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resourcegroup
  address_space       = var.cidr
  tags = var.tags
}