# ==========================================
# Route Table (UDR) Configuration Variables
# ==========================================
# This module creates a User Defined Route (UDR) table that forces all
# outbound traffic from AKS clusters through the Azure Firewall in the hub.
#
# Purpose:
# - Override default Azure routing
# - Force all egress through centralized firewall
# - Enable security filtering of outbound traffic
# - Provide centralized logging and monitoring
# - Implement zero-trust network architecture
#
# Default Azure Routing (Without UDR):
# - AKS pods route directly to internet via node public IP
# - No centralized control or filtering
# - No visibility into outbound traffic
# - Security policies cannot be enforced
#
# With UDR (This Module):
# - AKS pods route to Azure Firewall private IP
# - Firewall evaluates network and application rules
# - All egress traffic logged and monitored
# - Security policies enforced centrally
# - Single point of control for all spoke environments
#
# Route Table Configuration:
# 1. Default Route (0.0.0.0/0):
#    - Destination: All internet traffic
#    - Next hop: VirtualAppliance (Azure Firewall)
#    - Next hop IP: Firewall private IP (e.g., 10.55.96.5)
#
# 2. Firewall Public IP Route:
#    - Destination: Firewall's own public IP/32
#    - Next hop: Internet (direct)
#    - Prevents routing loop (firewall can reach internet)
#
# Traffic Flow:
# AKS Pod → 0.0.0.0/0 route match → Next hop: Firewall →
# Firewall evaluates rules → SNAT to firewall public IP → Internet
#
# Routing Loop Prevention:
# - Firewall needs internet access for management and egress
# - Without exception: Firewall → UDR → Firewall (loop)
# - With exception: Firewall → Internet (direct)
# - Route for firewall public IP/32 prevents loop
#
# Association:
# - Route table associated with AKS subnet
# - All resources in subnet use these routes
# - Takes precedence over default Azure routes
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the route table.
    
    Naming convention:
    - "jc-<environment>-spoke-route-table"
    
    Examples:
    - "jc-dev-spoke-route-table"
    - "jc-uat-spoke-route-table"
    
    Each spoke environment has its own route table for:
    - Independent management
    - Environment-specific troubleshooting
    - Clear separation of concerns
  EOT
  type    = string
  default = ""
}

variable "location" {
  description = "Azure region for route table. Should match spoke VNet location"
  type    = string
  default = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Spoke resource group name where route table will be created.
    Must be same resource group as the spoke VNet and AKS subnet.
  EOT
  type    = string
  default = ""
}

variable "fwprivateip" {
  description = <<-EOT
    Private IP address of the Azure Firewall in hub VNet.
    
    Retrieved from module-az-network-firewall output: privateip
    
    Example: "10.55.96.5"
    
    This is the next hop IP for the default route (0.0.0.0/0).
    All AKS outbound traffic is directed to this IP address.
    
    IP Assignment:
    - Dynamically assigned to firewall from AzureFirewallSubnet
    - Remains consistent unless firewall is redeployed
    - Should be documented for troubleshooting
    
    Traffic Flow:
    1. AKS pod sends packet to internet
    2. Routing table consulted
    3. 0.0.0.0/0 matches (default route)
    4. Next hop: VirtualAppliance at this IP
    5. Packet forwarded to firewall
    6. Firewall processes and forwards if rules allow
  EOT
  type    = string
  default = ""
}

variable "fwpublicip" {
  description = <<-EOT
    Public IP address of the Azure Firewall (with /32 CIDR notation).
    
    Format: "x.x.x.x/32" (must include /32)
    
    Retrieved from module-az-network-firewall output (formatted with /32)
    
    Example: "20.193.157.42/32"
    
    Purpose:
    - Creates exception route for firewall's own public IP
    - Prevents routing loop
    - Allows firewall to reach internet directly
    
    Why This Route is Needed:
    1. Without exception:
       - Firewall tries to reach internet
       - Matches 0.0.0.0/0 route in its own subnet
       - Routes to itself (loop)
       - Firewall cannot function
    
    2. With exception:
       - Firewall traffic to its public IP
       - Matches specific /32 route (more specific wins)
       - Routes directly to internet
       - Loop prevented
    
    Routing Loop Prevention:
    - More specific route (/32) takes precedence over general route (/0)
    - Firewall public IP gets direct internet route
    - All other traffic goes through firewall
    
    CIDR /32 Requirement:
    - /32 means single IP address
    - Ensures only firewall public IP gets exception
    - No other IPs benefit from direct internet route
  EOT
  type    = string
  default = ""
}

variable "subnetid" {
  description = <<-EOT
    Resource ID of the AKS subnet where route table will be associated.
    
    Retrieved from module-az-subnet output: subnet_out["aks-subnet"].id
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/virtualNetworks/{vnet}/subnets/aks-subnet
    
    Association Effect:
    - All resources in this subnet use these routes
    - Includes all AKS nodes and pods
    - Overrides default Azure routing
    
    Requirements:
    - Subnet must not already have route table associated
    - Or must replace existing route table association
    
    Multiple Subnets:
    - Each AKS subnet needs its own route table association
    - Can share same route table or use different ones
    - This infrastructure: One route table per spoke AKS subnet
  EOT
  type    = string
  default = ""
}

variable "tags" {
  description = <<-EOT
    Map of tags for resource organization and governance.
    
    Recommended tags:
    - Application: Application name
    - Owner: Team responsible
    - Stack: spoke
    - Environment: dev, uat, prod
    - Purpose: "AKS egress control via firewall"
  EOT
  type        = map(string)
  default     = {}
}