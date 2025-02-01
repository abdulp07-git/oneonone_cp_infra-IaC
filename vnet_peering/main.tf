resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  name                          = "hub-to-spoke-peering"
  resource_group_name           = var.module.hub_rg.hub_rg_name
  virtual_network_name          = var.hub_vnet_name
  remote_virtual_network_id     = var.module.client_vnet.client_vnet_id
  allow_virtual_network_access  = true
  allow_forwarded_traffic       = true
  allow_gateway_transit         = false
  use_remote_gateways           = false
}

resource "azurerm_virtual_network_peering" "client_to_hub" {
  name                          = "client-to-hub-peering"
  resource_group_name           = var.module.client_rg.client_rg_name
  virtual_network_name          = var.module.client_vnet.client_name_vnet
  remote_virtual_network_id     = var.module.hub_vnet.hub_vnet_id
  allow_virtual_network_access  = true
  allow_forwarded_traffic       = true
  allow_gateway_transit         = false
  use_remote_gateways           = false
}
