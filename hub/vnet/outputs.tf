output "waf_subnet_id" {
  value = azurerm_subnet.subnets["waf-subnet"].id
}
output "vnet_id" {
  value = azurerm_virtual_network.vnet.id
}

output "hub_name_vnet" {
  value = azurerm_virtual_network.vnet.name
}

output "backend_subnet_id" {
  description = "The ID of the backend subnet"
  value       = azurerm_subnet.subnets["backend-subnet"].id
}
