resource "azurerm_virtual_network_gateway_connection" "s2s-vpn-connection" {
  name = var.name
  location = var.location
  resource_group_name = var.resourcegroup
  type = "IPsec"
  virtual_network_gateway_id = var.vpn-gwy
  local_network_gateway_id = var.local-gwy
  shared_key = var.shared-key
  enable_bgp = false
  connection_protocol = "IKEv2"
}