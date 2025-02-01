resource "azurerm_virtual_network_peering" "peering_hub_to_client" {
    name = "${var.hub_name_vnet}-to-${var.client_name_vnet}"
    resource_group_name = var.hub_rg
    virtual_network_name = var.hub_name_vnet
    remote_virtual_network_id = var.client_vnet_id

    allow_virtual_network_access = true
    allow_forwarded_traffic      = false
    allow_gateway_transit        = false
    use_remote_gateways          = false

}

resource "azurerm_virtual_network_peering" "peering_client_to_hub" {
    name = "${var.client_name_vnet}-to-${var.hub_name_vnet}"
    resource_group_name = var.client_rg
    virtual_network_name = var.client_name_vnet
    remote_virtual_network_id = var.hub_vnet_id

    allow_virtual_network_access = true
    allow_forwarded_traffic      = false
    allow_gateway_transit        = false
    use_remote_gateways          = false
  
}