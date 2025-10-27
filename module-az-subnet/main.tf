
# ==========================================
# Subnet Module
# ==========================================
# This module creates subnets within a VNet with optional NSG association,
# service endpoints, and subnet delegation support.
#
# Subnet Characteristics:
# - Logical segmentation of VNet address space
# - Each subnet can have its own NSG and route table
# - Resources in same subnet can communicate freely
# - Cross-subnet traffic subject to NSG and route rules
# - Azure reserves 5 IPs per subnet (.0, .1, .2, .3, .255)
#
# Module Features:
# 1. Dynamic subnet creation from map variable
# 2. Optional NSG creation and association
# 3. Service endpoint configuration
# 4. Subnet delegation for Azure managed services
# 5. Default allow-all NSG rules (customize in production)
#
# NSG Rules (Current Configuration):
# - Allow ALL inbound traffic (priority 100)
# - Allow ALL outbound traffic (priority 101)
#
# SECURITY WARNING:
# These NSG rules are permissive for initial deployment.
# Replace with restrictive rules for production:
# - Allow only required inbound ports (22, 80, 443, etc.)
# - Allow only required outbound destinations
# - Use application security groups for granular control
# - Enable NSG flow logs for monitoring
#
# Service Endpoints:
# Enable direct connectivity to Azure services:
# - Microsoft.Storage: For storage accounts
# - Microsoft.Sql: For Azure SQL
# - Microsoft.KeyVault: For Key Vault
# - Traffic stays on Azure backbone (no internet)
#
# Subnet Delegation:
# Required for Azure managed services that need control:
# - PostgreSQL Flexible Server
# - Container Instances
# - App Service (VNet integration)
# - Delegated subnet is exclusive to that service
# ==========================================

# ==========================================
# Subnet Creation
# ==========================================
# Creates subnets dynamically from subnet_map variable
#
# for_each iteration:
# - Key: Subnet name (e.g., "aks-subnet")
# - Value: Subnet configuration (CIDR, NSG, delegation, endpoints)
#
# Dynamic delegation block:
# - Only created if delegation map is not empty
# - Enables Azure service control over subnet

resource "azurerm_subnet" "subnet" {  
    for_each             = var.subnet_map 
    name                 = each.key
    resource_group_name  = var.resourcegroup
    virtual_network_name = var.vnetname
    address_prefixes     = [each.value.cidr_block]
    service_endpoints    = each.value.service_endpoints

# ==========================================
  # Subnet Delegation (Conditional)
  # ==========================================
  # Created only when delegation configuration is provided
  #
  # Delegation grants Azure service permissions to:
  # - Create network interfaces in subnet
  # - Manage IP addresses
  # - Control network policies
  # - Implement service-specific networking
  #
  # Example: PostgreSQL Flexible Server
  # - Service: Microsoft.DBforPostgreSQL/flexibleServers
  # - Action: Microsoft.Network/virtualNetworks/subnets/join/action
  # - Result: PostgreSQL can manage its network interfaces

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

# ==========================================
# Network Security Group (Conditional)
# ==========================================
# Creates NSG only when is_nsg = true in subnet configuration
#
# Current Rules: ALLOW ALL (for initial deployment)
# - Inbound: Allow all protocols, ports, sources, destinations
# - Outbound: Allow all protocols, ports, sources, destinations
#
# PRODUCTION READINESS:
# Replace with restrictive rules before production deployment.
#
# Example Restrictive Rules:
# Inbound:
# - Priority 100: Allow SSH (22) from Bastion subnet only
# - Priority 110: Allow HTTPS (443) from Application Gateway only
# - Priority 120: Allow monitoring from monitoring subnet
# - Priority 4096: Deny all other inbound
#
# Outbound:
# - Priority 100: Allow DNS (53) to Azure DNS
# - Priority 110: Allow HTTPS (443) to Azure services
# - Priority 120: Allow NTP (123) to time servers
# - Priority 4096: Deny all other outbound
#
# NSG Best Practices:
# - Use lowest priority for most specific rules
# - Use service tags instead of IP ranges where possible
# - Enable NSG flow logs for troubleshooting
# - Create application security groups for granular control
# - Document each rule's purpose

resource "azurerm_network_security_group" "default-subnet-nsg" {
  for_each            = { for k, v in var.subnet_map : k => v if v.is_nsg }
  name                = "${var.name}-${each.key}-nsg"
  location            = var.location
  resource_group_name = var.resourcegroup

# ==========================================
  # Inbound Rule: Allow All (WARNING)
  # ==========================================
  # Allows all inbound traffic from any source to any destination
  #
  # Replace with specific rules for production:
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

# ==========================================
  # Outbound Rule: Allow All (WARNING)
  # ==========================================
  # Allows all outbound traffic to any destination
  #
  # Replace with specific rules for production:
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

# ==========================================
# NSG to Subnet Association
# ==========================================
# Associates NSG with subnet for traffic filtering
#
# Only created for subnets where is_nsg = true
#
# Special subnets that CANNOT have NSGs:
# - GatewaySubnet: VPN/ExpressRoute gateway
# - AzureFirewallSubnet: Azure Firewall
# - AzureFirewallManagementSubnet: Firewall management
#
# These subnets have is_nsg = false in configuration
resource "azurerm_subnet_network_security_group_association" "nsg-association" {
  for_each            = { for k, v in var.subnet_map : k => v if v.is_nsg }
  subnet_id              = azurerm_subnet.subnet[each.key].id 
  network_security_group_id = azurerm_network_security_group.default-subnet-nsg[each.key].id
}