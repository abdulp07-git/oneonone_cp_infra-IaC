# ==========================================
# VNet Peering Configuration Variables
# ==========================================
# This module creates VNet peering connections that enable network
# connectivity between VNets in the hub-spoke architecture.
#
# VNet Peering Characteristics:
# - Enables private connectivity between VNets
# - Traffic uses Azure backbone (no internet, no gateway)
# - Low latency, high bandwidth
# - Can peer VNets in different regions (global peering)
# - Can peer VNets in different subscriptions
# - Bilateral configuration required (both directions)
#
# Hub-Spoke Peering Architecture:
# 1. Hub → Spoke Peering:
#    - allow_gateway_transit = true (hub provides VPN gateway)
#    - allow_forwarded_traffic = true (hub firewall forwards traffic)
#    - use_remote_gateways = false (hub doesn't use remote gateway)
#
# 2. Spoke → Hub Peering:
#    - allow_gateway_transit = false (spoke doesn't provide gateway)
#    - allow_forwarded_traffic = true (spoke sends to hub firewall)
#    - use_remote_gateways = true (spoke uses hub's VPN gateway)
#
# 3. Spoke → Common Peering:
#    - Direct peering without gateway transit
#    - Both directions: allow_forwarded_traffic = true
#    - No gateway transit (VPN not needed)
#
# 4. Spoke → VMSS Peering:
#    - Direct peering for CI/CD access
#    - Both directions: allow_forwarded_traffic = true
#    - No gateway transit
#
# Traffic Flow Examples:
# - Spoke AKS → Hub Firewall: Via hub peering, forwarded traffic
# - Spoke AKS → Internet: Via hub peering → hub firewall → internet
# - Spoke AKS → On-premises: Via hub peering → hub VPN gateway
# - Spoke VM → Common SonarQube: Direct via spoke-common peering
#
# IMPORTANT: Non-transitive by default
# - Spoke A cannot reach Spoke B directly
# - Traffic must route through hub (hub firewall or NVA)
# - Use UDR to route spoke-to-spoke via hub
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the peering connection.
    
    Naming Convention:
    - Hub to Spoke: "jc-<env>-hub-spoke-peering"
    - Spoke to Hub: "jc-<env>-spoke-hub-peering"
    - Spoke to Common: "jc-<env>-spoke-common-peering"
    - Spoke to VMSS: "jc-<env>-spoke-vmss-peering"
    
    Examples:
    - "jc-dev-hub-spoke-peering": Hub to dev spoke
    - "jc-dev-spoke-hub-peering": Dev spoke to hub
    - "jc-dev-spoke-common-peering": Dev spoke to common
    
    Best practices:
    - Include direction in name for clarity
    - Use consistent naming across all peerings
    - Document which VNet is local and which is remote
  EOT
  type    = string
  default = ""
}

variable "location" {
  description = <<-EOT
    Azure region for metadata (not used in peering configuration).
    
    VNet peering works across regions (global peering).
    Location doesn't restrict peering creation.
    
    Provided for consistency with other modules.
  EOT
  type    = string
  default = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group containing the LOCAL VNet.
    
    Must match the resource group of the VNet specified in vnetname.
    
    Example:
    - Local VNet: jc-default-hub-vnet (in jc-default-hub-rg)
    - Resource group: jc-default-hub-rg
  EOT
  type    = string
  default = ""
}

variable "vnetname" {
  description = <<-EOT
    Name of the LOCAL virtual network (source of peering).
    
    This is the VNet where the peering configuration is created.
    
    Examples:
    - Hub VNet: "jc-default-hub-vnet"
    - Dev Spoke VNet: "jc-dev-spoke-vnet"
    - UAT Spoke VNet: "jc-uat-spoke-vnet"
    - Common VNet: "jc-common-vnet"
    
    Retrieved from module-az-virtual-network output: name
  EOT
  type    = string
  default = ""
}

variable "remotevnetid" {
  description = <<-EOT
    Resource ID of the REMOTE virtual network (destination of peering).
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/virtualNetworks/{name}
    
    This is the VNet that the local VNet will peer with.
    
    Examples:
    - Hub to Dev Spoke: Remote VNet ID = dev spoke VNet ID
    - Dev Spoke to Hub: Remote VNet ID = hub VNet ID
    
    Retrieved from module-az-virtual-network output: id
    
    Cross-Subscription Peering:
    - Remote VNet can be in different subscription
    - Requires appropriate RBAC permissions
    - Both subscriptions must be in same AAD tenant
  EOT
  type    = string
  default = ""
}

variable "allow_virtual_network_access" {
  description = <<-EOT
    Enable connectivity between the two peered VNets.
    
    When true:
    - Resources in local VNet can communicate with remote VNet
    - Private IPs are routable between VNets
    - No NAT required
    
    When false:
    - No connectivity between VNets (peering inactive)
    - Used for temporary peering suspension
    
    Typical value: true (always enabled for hub-spoke)
    
    Use case for false:
    - Temporarily disable connectivity for maintenance
    - Testing network isolation
    - Troubleshooting connectivity issues
  EOT
  type    = bool
}

variable "allow_forwarded_traffic" {
  description = <<-EOT
    Allow traffic forwarded from remote VNet to flow to local VNet.
    
    When true:
    - Traffic from remote VNet can be forwarded by NVA or firewall
    - Enables hub-spoke routing patterns
    - Required for firewall/NVA in hub
    
    When false:
    - Only direct traffic from remote VNet allowed
    - Forwarded traffic is dropped
    
    Hub-Spoke Configuration:
    - Hub → Spoke: true (hub forwards to spoke via firewall)
    - Spoke → Hub: true (spoke sends to hub for routing)
    - Spoke → Spoke: Not applicable (no direct peering)
    
    Example Flow:
    1. Spoke A VM sends packet to Spoke B VM
    2. UDR routes to hub firewall (forwarded traffic)
    3. Hub firewall forwards to Spoke B (requires allow_forwarded_traffic = true)
  EOT
  type    = bool
}

variable "allow_gateway_transit" {
  description = <<-EOT
    Allow local VNet to share its VPN/ExpressRoute gateway with remote VNet.
    
    When true:
    - Remote VNet can use local VNet's gateway
    - Enables shared gateway architecture
    - Local VNet provides transit to on-premises
    
    When false:
    - Gateway not shared with remote VNet
    - Remote VNet needs its own gateway or uses different path
    
    Hub-Spoke Configuration:
    - Hub → Spoke: true (hub shares VPN gateway with spokes)
    - Spoke → Hub: false (spoke doesn't provide gateway)
    - Spoke → Common: false (no gateway sharing)
    
    Requirements:
    - Local VNet must have VPN or ExpressRoute gateway
    - Only one VNet in peering can have gateway transit enabled
    - Remote VNet must set use_remote_gateways = true
    
    On-Premises Connectivity:
    - Spoke VMs can reach on-premises via hub gateway
    - No need for gateway in each spoke (cost savings)
  EOT
  type    = bool
}

variable "use_remote_gateways" {
  description = <<-EOT
    Use remote VNet's VPN/ExpressRoute gateway for transit.
    
    When true:
    - Local VNet uses remote VNet's gateway
    - Enables access to on-premises networks
    - Remote VNet must have allow_gateway_transit = true
    
    When false:
    - Local VNet doesn't use remote gateway
    - Uses own gateway or no gateway access
    
    Hub-Spoke Configuration:
    - Hub → Spoke: false (hub doesn't use spoke gateway)
    - Spoke → Hub: true (spoke uses hub's VPN gateway)
    - Spoke → Common: false (no gateway needed)
    
    Requirements:
    - Remote VNet must have gateway deployed
    - Remote VNet must set allow_gateway_transit = true
    - Only one peering direction can use remote gateway
    - Cannot be true if local VNet has its own gateway
    
    On-Premises Access:
    - Spoke sets use_remote_gateways = true
    - Hub sets allow_gateway_transit = true
    - Result: Spoke can reach on-premises via hub gateway
    
    Gateway Deployment Timing:
    - If true, remote gateway must exist before peering
    - Peering fails if gateway missing
    - Deploy gateway first, then create peering
  EOT
  type    = bool
}