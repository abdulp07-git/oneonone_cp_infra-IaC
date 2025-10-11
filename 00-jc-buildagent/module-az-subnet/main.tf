
resource "azurerm_subnet" "subnet" {  
    for_each             = var.subnet_map 
    name                 = each.key
    resource_group_name  = var.resourcegroup
    virtual_network_name = var.vnetname
    address_prefixes     = [each.value.cidr_block]
    service_endpoints    = each.value.service_endpoints
   dynamic "delegation" {
    for_each = length(keys(each.value.delegation)) != 0 ? [each.value.delegation] : []

    content {
      name    = delegation.value.name
      service_delegation {
        name    = delegation.value.service
        actions = delegation.value.actions
      }
    }
  }
}

resource "azurerm_network_security_group" "default-subnet-nsg" {
  for_each            = { for k, v in var.subnet_map : k => v if v.is_nsg }
  name                = "${var.name}-${each.key}-nsg"
  location            = var.location
  resource_group_name = var.resourcegroup

  security_rule {
    name                       = "AllowAllInbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "AllowAllOutbound"
    priority                   = 101
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
  
  tags = var.tags
}

resource "azurerm_subnet_network_security_group_association" "nsg-association" {
  for_each            = { for k, v in var.subnet_map : k => v if v.is_nsg }
  subnet_id              = azurerm_subnet.subnet[each.key].id 
  network_security_group_id = azurerm_network_security_group.default-subnet-nsg[each.key].id
}