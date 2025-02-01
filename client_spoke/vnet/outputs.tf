output "client_name_vnet" {
  description = "The name of the client virtual network"
  value       = azurerm_virtual_network.client_vnet.name
}

#output "client_vnet_id" {
 #   description = "value of client vnet id"
 #   value = azurerm_virtual_network.client_vnet.id
  
#}

output "vnet_id" {
  value = azurerm_virtual_network.client_vnet.id
}

