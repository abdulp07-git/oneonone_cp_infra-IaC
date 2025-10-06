output "apim-name" {
  value = azurerm_api_management.apim.name
}

output "gateway-url" {
  value = azurerm_api_management.apim.gateway_url
}

output "apim-pvt-ip" {
  value = azurerm_api_management.apim.private_ip_addresses
}
