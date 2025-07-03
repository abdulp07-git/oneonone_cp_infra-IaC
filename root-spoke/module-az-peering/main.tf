resource "azurerm_virtual_network_peering" "peering" {
  name                      = var.name
  resource_group_name       = var.resourcegroup
  virtual_network_name      = var.vnetname
  remote_virtual_network_id = var.remotevnetid

  allow_virtual_network_access = var.allow_virtual_network_access
  allow_forwarded_traffic      = var.allow_forwarded_traffic
  allow_gateway_transit        = var.allow_gateway_transit
  use_remote_gateways          = var.use_remote_gateways
}