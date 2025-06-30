output "privateip" {
  value = azurerm_firewall.firewall.ip_configuration[0].private_ip_address
}

output "name" {
  value = azurerm_firewall.firewall.name
}


