# ==========================================
# Subnet Outputs
# ==========================================
# This output provides subnet information as a map for easy reference
# by other modules that need to deploy resources into specific subnets

# ==========================================
# Subnet Map Output
# ==========================================

output "subnet_out" {

  description = <<-EOT
    Map of all created subnets with their IDs and names.
    
    Structure:
    {
      "<subnet-name>" = {
        id   = "/subscriptions/.../subnets/<subnet-name>"
        name = "<subnet-name>"
      }
    }
    
    Used by:
    - AKS module: Requires subnet ID for node deployment
    - VM modules: Requires subnet ID for NIC attachment
    - PostgreSQL module: Requires delegated subnet ID
    - Application Gateway: Requires subnet ID
    - Azure Firewall: Requires AzureFirewallSubnet ID
    - Route table module: Requires subnet ID for UDR association
    - Private endpoints: Requires subnet ID
    
    Usage Examples:
    
    1. AKS Deployment:
       module "aks" {
         subnetid = module.spoke_subnet.subnet_out["aks-subnet"].id
         ...
       }
    
    2. VM NIC Creation:
       resource "azurerm_network_interface" "nic" {
         subnet_id = module.hub_subnet.subnet_out["vm-subnet"].id
         ...
       }
    
    3. PostgreSQL Flexible Server:
       module "postgres" {
         subnetid = module.spoke_subnet.subnet_out["db-subnet"].id
         vnetid   = module.spoke_vnet.id
         ...
       }
    
    4. Application Gateway:
       module "app_gateway" {
         apgw_subnet = module.hub_subnet.subnet_out["apgw-subnet"].id
         ...
       }
    
    5. Route Table Association:
       module "route_table" {
         subnetid = module.spoke_subnet.subnet_out["aks-subnet"].id
         ...
       }
    
    6. Private Endpoint:
       resource "azurerm_private_endpoint" "pe" {
         subnet_id = module.spoke_subnet.subnet_out["shared-subnet"].id
         ...
       }
    
    Subnet Naming Convention:
    - Hub VNet: AzureBastionSubnet, vm-subnet, apgw-subnet, apim-subnet,
                GatewaySubnet, AzureFirewallSubnet, etc.
    - Spoke VNets: aks-subnet, db-subnet, shared-subnet
    - Common VNet: vm-subnet
    
    Special Subnet Names:
    Some subnet names are REQUIRED by Azure (case-sensitive):
    - "AzureBastionSubnet": For Azure Bastion
    - "GatewaySubnet": For VPN/ExpressRoute Gateway
    - "AzureFirewallSubnet": For Azure Firewall
    - "AzureFirewallManagementSubnet": For Firewall Management
    
    Reserved IP Addresses:
    Each subnet has 5 IPs reserved by Azure:
    - x.x.x.0: Network address
    - x.x.x.1: Default gateway
    - x.x.x.2, x.x.x.3: Azure DNS
    - x.x.x.255: Broadcast address
    
    Example for 10.56.16.0/20 subnet:
    - Total IPs: 4,096
    - Reserved: 5
    - Usable: 4,091
    
    The output uses for_each result to create a map where:
    - Key: Subnet name (e.g., "aks-subnet")
    - Value: Object with id and name properties
    
    This allows easy access: module.subnets.subnet_out["aks-subnet"].id
  EOT
  value = {
    for k, v in azurerm_subnet.subnet : k => {
      id   = v.id
      name = v.name
    }
  }
}