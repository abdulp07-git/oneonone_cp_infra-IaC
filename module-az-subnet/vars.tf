# ==========================================
# Subnet Configuration Variables
# ==========================================
# This module creates subnets within a VNet with support for:
# - Network Security Groups (NSGs) for traffic filtering
# - Service endpoints for direct Azure service connectivity
# - Subnet delegation for Azure managed services
# - Dynamic NSG creation and association
#
# Subnet Types in Infrastructure:
# 1. Hub VNet Subnets:
#    - AzureBastionSubnet: Azure Bastion host
#    - vm-subnet: Management VMs
#    - vpn-subnet: VPN gateway resources
#    - apgw-subnet: Application Gateway
#    - apim-subnet: API Management
#    - GatewaySubnet: VPN/ExpressRoute gateway
#    - AzureFirewallSubnet: Azure Firewall
#    - AzureFirewallManagementSubnet: Firewall management
#
# 2. Spoke VNet Subnets:
#    - aks-subnet: AKS cluster nodes
#    - db-subnet: PostgreSQL Flexible Server (delegated)
#    - shared-subnet: VMs, storage endpoints
#
# 3. Common VNet Subnets:
#    - vm-subnet: Infrastructure VMs (SonarQube, Vault)
#
# Key Concepts:
# - Subnets segment VNet address space
# - NSGs control inbound/outbound traffic at subnet level
# - Service endpoints enable private connectivity to Azure services
# - Delegation grants Azure services control over subnet
# - Each subnet gets 5 reserved IPs from Azure
# ==========================================

variable "name" {
  description = <<-EOT
    Base name used for NSG naming convention.
    
    NSG names constructed as: <n>-<subnet-key>-nsg
    
    Example:
    - name = "jc-dev-spoke"
    - subnet_key = "aks-subnet"
    - Result: "jc-dev-spoke-aks-subnet-nsg"
    
    This ensures NSG names are unique and descriptive.
  EOT
  type    = string
  default = ""
}

variable "location" {
  description = "Azure region where NSGs will be created. Should match VNet location"
  type    = string
  default = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group name where subnets and NSGs will be created.
    
    Must be the same resource group as the parent VNet.
    All subnets and NSGs are created in VNet's resource group.
  EOT
  type    = string
  default = ""
}

variable "vnetname" {
  description = <<-EOT
    Name of the parent VNet where subnets will be created.
    
    Retrieved from module-az-virtual-network output: name
    
    Example: "jc-dev-spoke-vnet"
    
    All subnets are created within this VNet and inherit its location.
  EOT
  type    = string
  default = ""
}

variable "tags" {
  description = "Map of tags applied to NSGs for organization and governance"
  type        = map(string)
  default     = {}
}

variable "subnet_map" {
  description = <<-EOT
    Map of subnets to create with their configurations.
    
    Structure:
    {
      "<subnet-name>" = {
        cidr_block        = "<CIDR>"           # Subnet address range
        is_nsg            = <true|false>       # Create and attach NSG
        delegation        = {}                 # Subnet delegation config
        service_endpoints = []                 # Azure service endpoints
      }
    }
    
    CIDR Planning:
    - Must be within parent VNet address space
    - Cannot overlap with other subnets
    - Azure reserves 5 IPs: .0, .1, .2, .3, .255
    - Recommended sizes: /20 (4091 usable), /24 (251 usable)
    
    NSG (is_nsg):
    - true: Creates NSG with allow-all rules and associates with subnet
    - false: No NSG created (for special subnets like GatewaySubnet)
    
    Special subnets that CANNOT have NSGs:
    - GatewaySubnet (VPN/ExpressRoute gateway)
    - AzureFirewallSubnet (Azure Firewall)
    - AzureFirewallManagementSubnet (Firewall management)
    
    Delegation:
    - Grants Azure service exclusive control of subnet
    - Required for: PostgreSQL Flexible Server, Container Instances, etc.
    - No other resources can be deployed in delegated subnet
    
    Structure:
    delegation = {
      name    = "<delegation-name>"
      service = "<Azure-service>"
      actions = ["<network-actions>"]
    }
    
    PostgreSQL Delegation Example:
    delegation = {
      name    = "postgresdelegation"
      service = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
    
    Service Endpoints:
    - Enable direct connectivity to Azure services
    - Traffic stays on Azure backbone (no internet)
    - Better performance and security
    - Common endpoints: Microsoft.Storage, Microsoft.Sql, Microsoft.KeyVault
    
    Example Configuration:
    subnet_map = {
      "aks-subnet" = {
        cidr_block        = "10.56.16.0/20"
        is_nsg            = true
        delegation        = {}
        service_endpoints = ["Microsoft.Storage"]
      }
      "db-subnet" = {
        cidr_block = "10.56.32.0/20"
        is_nsg     = true
        delegation = {
          name    = "postgresdelegation"
          service = "Microsoft.DBforPostgreSQL/flexibleServers"
          actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
        }
        service_endpoints = ["Microsoft.Storage"]
      }
      "GatewaySubnet" = {
        cidr_block        = "10.55.80.0/20"
        is_nsg            = false    # GatewaySubnet cannot have NSG
        delegation        = {}
        service_endpoints = []
      }
    }
  EOT
  default = {}
}