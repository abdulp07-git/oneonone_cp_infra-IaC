resource "azurerm_virtual_network_gateway" "vpn-gwy" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resourcegroup
  type                = "Vpn"
  vpn_type            = "RouteBased"
  active_active       = false
  enable_bgp          = false
  sku                 = "VpnGw1"
  ip_configuration {
    name                            = "vpngw-ipconf"
    public_ip_address_id            = var.vpn_gwy_pip
    private_ip_address_allocation   = "Dynamic"
    subnet_id                       = var.gwysubnet
  }
}