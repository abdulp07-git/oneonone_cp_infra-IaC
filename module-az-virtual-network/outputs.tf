
# ==========================================
# Virtual Network Outputs
# ==========================================
# These outputs provide essential VNet information for dependent resources
# like subnets, peering, DNS zones, and service deployments

# ==========================================
# VNet Name
# ==========================================
output "name" {
  description = <<-EOT
    Name of the virtual network.
    
    Used by:
    - module-az-subnet: Parent VNet for subnet creation
    - module-az-peering: VNet name for peering configuration
    - Reference in other modules requiring VNet name
    
    Subnet creation requires VNet name:
    resource "azurerm_subnet" "subnet" {
      virtual_network_name = module.hub_vnet.name
      ...
    }
    
    Peering requires both local and remote VNet names.
    
    Example: "jc-dev-spoke-vnet"
  EOT
  value = azurerm_virtual_network.vnet.name
}

output "id" {
  description = <<-EOT
    Azure resource ID of the virtual network.
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/virtualNetworks/{name}
    
    Used by:
    - module-az-peering: Remote VNet ID for peering establishment
    - module-az-dns-zone-link: VNet ID for DNS zone linkage
    - Private DNS zone association
    - PostgreSQL VNet integration (vnetid parameter)
    - Role assignments and RBAC policies
    
    VNet Peering Example:
    resource "azurerm_virtual_network_peering" "hub_to_spoke" {
      virtual_network_name      = hub_vnet.name
      remote_virtual_network_id = spoke_vnet.id  # This output
      ...
    }
    
    DNS Zone Link Example:
    resource "azurerm_private_dns_zone_virtual_network_link" "link" {
      private_dns_zone_name = dns_zone.name
      virtual_network_id    = vnet.id  # This output
      ...
    }
    
    PostgreSQL VNet Integration:
    - Requires VNet ID for delegated subnet validation
    - Private DNS zone linked to this VNet
    
    The ID is used whenever other resources need to reference this VNet.
  EOT
  value = azurerm_virtual_network.vnet.id
}
