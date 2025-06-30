resource "azurerm_route_table" "route" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resourcegroup

  route {
    name           = "route-internal"
    address_prefix = "0.0.0.0/0"
    next_hop_type  = "VirtualAppliance"
    next_hop_in_ip_address = var.fwprivateip
  }

  route {
    name           = "route-internet"
    address_prefix = var.fwpublicip
    next_hop_type  = "Internet"
  }

   tags  = var.tags
}

resource "azurerm_subnet_route_table_association" "route-table-association" {
  subnet_id      = var.subnetid
  route_table_id = azurerm_route_table.route.id
}
