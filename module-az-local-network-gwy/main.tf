resource "azurerm_local_network_gateway" "local-ngwy" {
  name = var.name
  location = var.location
  resource_group_name = var.resourcegroup
  gateway_address = var.onprem-pip
  address_space = var.onprem-cidr
}
