output "gateway_ip" {
  value = azurerm_public_ip.app_gateway_ip.ip_address
}

output "gateway_name" {
  value = azurerm_application_gateway.app_gateway.name
}
