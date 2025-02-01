resource "azurerm_virtual_network" "vnet" {
  name                = var.hub_name_vnet
  location            = var.location
  resource_group_name = var.hub_rg
  address_space       = var.hub_address_space
}

resource "azurerm_subnet" "subnets" {
  for_each = var.subnets

  name                 = each.value.name
  resource_group_name  = var.hub_rg
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = [each.value.address_prefix]

  depends_on = [azurerm_virtual_network.vnet]
}

output "subnet_ids" {
  description = "Map of subnet names to subnet IDs"
  value       = { for subnet_key, subnet in azurerm_subnet.subnets : subnet_key => subnet.id }
}

