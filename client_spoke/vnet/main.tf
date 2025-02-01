resource "azurerm_virtual_network" "client_vnet" {
  name                = var.client_name_vnet
  location            = var.location
  resource_group_name = var.client_rg
  address_space       = var.client_address_space
}

resource "azurerm_subnet" "client_subnets" {
  for_each = var.subnets
  
  name                 = each.value.name
  resource_group_name  = var.client_rg
  virtual_network_name = azurerm_virtual_network.client_vnet.name
  address_prefixes     = [each.value.address_prefix]
}
