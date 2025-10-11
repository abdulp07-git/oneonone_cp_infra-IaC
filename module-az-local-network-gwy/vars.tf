# ==========================================
# Local Network Gateway Configuration Variables
# ==========================================
# This module creates a Local Network Gateway resource that represents
# the on-premises VPN endpoint in Azure for site-to-site VPN connections.
#
# What is a Local Network Gateway:
# - Azure representation of on-premises network infrastructure
# - Contains public IP address of on-premises VPN device
# - Lists on-premises network address spaces
# - Required component for site-to-site VPN setup
#
# Site-to-Site VPN Architecture:
# ┌─────────────────────────────────────────────────┐
# │ Azure (Hub VNet)                                │
# │ ┌─────────────────────────────────────────────┐ │
# │ │ Virtual Network Gateway (VPN Gateway)       │ │
# │ │ Public IP: 20.x.x.x                         │ │
# │ └─────────────────────────────────────────────┘ │
# └─────────────────────────────────────────────────┘
#                    │
#                    │ IPsec Tunnel
#                    │
# ┌─────────────────────────────────────────────────┐
# │ On-Premises                                     │
# │ ┌─────────────────────────────────────────────┐ │
# │ │ Local Network Gateway (logical in Azure)   │ │
# │ │ On-Prem Public IP: 203.x.x.x                │ │
# │ │ On-Prem Networks: 192.168.0.0/16            │ │
# │ └─────────────────────────────────────────────┘ │
# └─────────────────────────────────────────────────┘
#
# VPN Connection Components:
# 1. Virtual Network Gateway (in Azure, created separately)
# 2. Local Network Gateway (this module - represents on-premises)
# 3. Connection (links the two, created separately)
#
# Purpose in Hub-Spoke:
# - Enables hybrid connectivity to on-premises datacenter
# - Spoke VNets access on-premises via hub gateway transit
# - Centralized VPN connection in hub
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the local network gateway resource.
    
    This is a logical Azure resource representing the on-premises side.
    The actual VPN device on-premises has its own hostname/name.
    
    Naming Convention:
    - Include environment: jc-{env}-localnetgwy
    - Descriptive of purpose: jc-default-hub-localnetgwy
    
    Example:
    - "jc-default-hub-localnetgwy" for hub environment
    - "jc-prod-localnetgwy" for production
    
    Best Practices:
    - Use consistent naming across VPN components
    - Include "localnetgwy" for clarity
    - Avoid generic names like "onprem" or "vpn"
  EOT
  type        = string
  default     = ""
}

variable "location" {
  description = <<-EOT
    Azure region where the local network gateway metadata is stored.
    
    Note: This is only for Azure resource metadata.
    The actual on-premises location can be anywhere in the world.
    
    Best Practice:
    - Use same region as Virtual Network Gateway
    - Typically the hub region (e.g., "centralindia")
    
    Why Region Matters:
    - Faster metadata operations
    - Consistent with other hub resources
    - Easier management in portal
    
    Example: "centralindia"
  EOT
  type        = string
  default     = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group where the local network gateway will be created.
    
    Best Practice:
    - Use hub resource group (e.g., jc-default-hub-rg)
    - Same resource group as Virtual Network Gateway
    - Centralizes all VPN components
    
    Why Hub Resource Group:
    - VPN components belong to hub infrastructure
    - Easier to manage all networking resources together
    - Consistent with hub-spoke design
    
    Example: "jc-default-hub-rg"
  EOT
  type        = string
  default     = ""
}

variable "onprem-cidr" {
  description = <<-EOT
    List of on-premises network CIDR ranges.
    
    These are the IP address spaces that exist on-premises and should
    be reachable via the VPN tunnel from Azure.
    
    Purpose:
    - Azure routes traffic to these CIDRs through the VPN tunnel
    - Defines which destinations go over VPN vs internet
    - Used by Azure routing tables automatically
    
    Format: List of CIDR strings
    Example:
    ```hcl
    onprem-cidr = [
      "192.168.40.0/24",   # On-prem office network
      "192.168.43.0/24",   # On-prem datacenter network
      "192.168.30.0/24"    # On-prem management network
    ]
    ```
    
    Important Considerations:
    1. No Overlap with Azure:
       - Must NOT overlap with hub VNet CIDR (10.55.0.0/16)
       - Must NOT overlap with any spoke VNet CIDRs
       - Must NOT overlap with AKS service CIDRs
       - Overlap causes routing conflicts and connection failures
    
    2. Complete Address Space:
       - Include ALL on-premises networks that need access
       - Missing networks won't be routable from Azure
       - Can add more ranges later if needed
    
    3. Subnet vs Supernet:
       - Can use individual subnets (192.168.1.0/24)
       - Or use supernets if contiguous (192.168.0.0/16)
       - More specific is better for troubleshooting
    
    Example Configuration:
    ```
    On-Premises Networks:
    - Office LAN: 192.168.40.0/24
    - Server Farm: 192.168.43.0/24
    - Management: 192.168.30.0/24
    
    Azure Networks:
    - Hub VNet: 10.55.0.0/16
    - Dev Spoke: 10.56.0.0/16
    - UAT Spoke: 10.57.0.0/16
    
    No overlap = ✓ Good configuration
    ```
    
    Traffic Flow:
    1. Azure VM sends packet to 192.168.40.10
    2. Azure sees destination in onprem-cidr list
    3. Routes packet to Virtual Network Gateway
    4. VPN tunnel sends to on-premises
    5. On-premises VPN device forwards to destination
    
    Troubleshooting:
    - If on-prem host unreachable, verify CIDR is listed
    - Check on-prem VPN device has return routes to Azure
    - Use "Effective Routes" in Azure portal to verify routing
    
    Adding New Networks:
    - Update this variable with new CIDR
    - Run terraform apply
    - Routes automatically updated
    - No VPN tunnel downtime required
  EOT
  type        = list(string)
  default     = []
}

variable "onprem-pip" {
  description = <<-EOT
    Public IP address of the on-premises VPN device.
    
    This is the internet-facing IP address that Azure will connect to
    for establishing the IPsec VPN tunnel.
    
    Format: IPv4 address (e.g., "203.115.106.82")
    
    Requirements:
    1. Static Public IP:
       - Must be static (not DHCP-assigned)
       - Should not change (or VPN breaks)
       - Document IP with ISP/network team
    
    2. Reachable from Internet:
       - Not behind carrier-grade NAT
       - Firewall allows inbound UDP 500 (IKE)
       - Firewall allows inbound UDP 4500 (NAT-T)
       - Firewall allows ESP protocol (IP protocol 50)
    
    3. Configured on VPN Device:
       - VPN device's WAN interface IP
       - Or NAT'd public IP that forwards to VPN device
    
    Example:
    ```hcl
    onprem-pip = "203.115.106.82"
    ```
    
    Common Scenarios:
    
    1. Direct Connection:
    ```
    Internet → [203.115.106.82 - VPN Device] → On-Prem Network
    VPN device WAN IP = 203.115.106.82
    Use this IP in onprem-pip
    ```
    
    2. Behind Firewall (NAT):
    ```
    Internet → [203.115.106.82 - Firewall] → [10.0.0.1 - VPN Device] → On-Prem
    Firewall public IP = 203.115.106.82
    Firewall NAT/port-forward to VPN device
    Use firewall public IP (203.115.106.82) in onprem-pip
    ```
    
    VPN Tunnel Establishment:
    1. Azure VPN Gateway initiates connection to this IP
    2. IPsec IKE negotiation starts
    3. Pre-shared key validates both sides
    4. IPsec tunnel established
    5. Traffic flows over encrypted tunnel
    
    Troubleshooting:
    
    IP Not Reachable:
    ```bash
    # Test from Azure VM with public IP
    ping 203.115.106.82
    
    # Test IKE port
    nc -u -v 203.115.106.82 500
    ```
    
    Wrong IP Configured:
    - Symptoms: VPN tunnel stuck in "Connecting" state
    - Solution: Verify IP with network team
    - Check: Can Azure reach this IP on ports 500/4500?
    
    IP Changed:
    - Update this variable with new IP
    - Run terraform apply
    - VPN reconnects with new IP
    - Brief downtime during update
    
    Security Notes:
    - This IP is public knowledge once VPN configured
    - Ensure VPN device has strong authentication
    - Use complex pre-shared key (32+ characters)
    - Enable logging on VPN device
    - Monitor for unauthorized connection attempts
    
    High Availability:
    - For redundancy, configure two on-prem VPN devices
    - Each with its own public IP
    - Requires two Local Network Gateways
    - Active-active or active-passive configuration
    
    ISP Considerations:
    - Document IP with ISP (business SLA)
    - Arrange static IP assignment
    - Understand ISP change notification process
    - Have fallback connectivity plan
  EOT
  type        = string
  default     = ""
}