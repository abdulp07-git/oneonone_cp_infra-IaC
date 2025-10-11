# ==========================================
# Virtual Network Gateway (VPN Gateway) Variables
# ==========================================
# This module creates an Azure Virtual Network Gateway (VPN Gateway)
# that enables secure site-to-site VPN connectivity between Azure
# and on-premises networks.
#
# Virtual Network Gateway Overview:
# A VPN gateway is a specific type of virtual network gateway that
# sends encrypted traffic between Azure VNet and another location
# (on-premises or another cloud) over the public internet.
#
# Gateway Types:
# 1. VPN Gateway (this module):
#    - IPsec/IKE VPN tunnels
#    - Site-to-Site (S2S) connections
#    - Point-to-Site (P2S) connections
#    - VNet-to-VNet connections
#    - Supports multiple protocols (IKEv2, OpenVPN, SSTP)
#
# 2. ExpressRoute Gateway (not this module):
#    - Private connection via service provider
#    - Higher bandwidth and reliability
#    - More expensive
#    - No encryption (private circuit)
#
# Site-to-Site VPN Architecture:
# ┌─────────────────────────────────────────────────────────┐
# │ Azure Hub VNet (10.55.0.0/16)                           │
# │ ┌─────────────────────────────────────────────────────┐ │
# │ │ GatewaySubnet (10.55.80.0/20)                       │ │
# │ │ ┌─────────────────────────────────────────────────┐ │ │
# │ │ │ Virtual Network Gateway (THIS MODULE)           │ │ │
# │ │ │ - Type: VPN                                     │ │ │
# │ │ │ - VPN Type: RouteBased                          │ │ │
# │ │ │ - SKU: VpnGw1                                   │ │ │
# │ │ │ - Public IP: 20.x.x.x                           │ │ │
# │ │ └─────────────────────────────────────────────────┘ │ │
# │ └─────────────────────────────────────────────────────┘ │
# └─────────────────────────────────────────────────────────┘
#                          │
#                          │ IPsec Tunnel
#                          │ (Encrypted over Internet)
#                          │
# ┌─────────────────────────────────────────────────────────┐
# │ On-Premises Network                                     │
# │ ┌─────────────────────────────────────────────────────┐ │
# │ │ On-Premises VPN Device                              │ │
# │ │ - Public IP: 203.115.106.82                         │ │
# │ │ - Supports IKEv2                                    │ │
# │ │ - Routes to Azure: 10.55.0.0/16, 10.56.0.0/16, etc.│ │
# │ └─────────────────────────────────────────────────────┘ │
# └─────────────────────────────────────────────────────────┘
#
# Prerequisites:
# Before creating VPN Gateway:
# ✓ VNet created with GatewaySubnet
# ✓ GatewaySubnet must be named exactly "GatewaySubnet"
# ✓ GatewaySubnet minimum size: /29 (8 IPs)
# ✓ Recommended size: /27 (32 IPs) or larger
# ✓ Public IP address created (Standard SKU)
# ✓ On-premises VPN device configured and ready
# ✓ Pre-shared key agreed upon with network team
#
# Deployment Time:
# VPN Gateway deployment takes 30-45 minutes
# - Azure provisions gateway VMs in backend
# - Configures routing and networking
# - Cannot be accelerated
# - Plan accordingly in deployment pipelines
#
# Cost Considerations:
# VPN Gateway has hourly charges:
# - VpnGw1: ~$140/month (continuous running)
# - VpnGw2: ~$360/month
# - VpnGw3: ~$1,150/month
# - Plus data transfer charges (egress)
# - Gateway charges even when not connected
# - Consider VpnGw1 for dev/test, higher SKUs for production
#
# Hub-Spoke Integration:
# In hub-spoke architecture, VPN gateway in hub provides:
# - Centralized on-premises connectivity
# - Gateway transit for spoke VNets (via peering)
# - Single point of management
# - Cost optimization (one gateway for all spokes)
#
# Spoke Access Pattern:
# 1. Spoke VNet peers with hub (use_remote_gateways = true)
# 2. Hub VNet peering allows gateway transit (allow_gateway_transit = true)
# 3. Spoke resources can reach on-premises via hub gateway
# 4. No need for gateway in each spoke (cost savings)
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the virtual network gateway (VPN gateway).
    
    Naming Convention:
    - Include environment: "jc-{env}-vnetgwy"
    - Hub gateway: "jc-default-hub-vnetgwy"
    - DR gateway: "jc-dr-vnetgwy"
    
    Examples:
    ```hcl
    # Hub VPN gateway
    name = "jc-default-hub-vnetgwy"
    
    # Production VPN gateway
    name = "jc-prod-vnetgwy"
    
    # DR VPN gateway
    name = "jc-dr-vnetgwy"
    ```
    
    Best Practices:
    ✓ Include "vnetgwy" or "vpngw" for clarity
    ✓ Indicate environment in name
    ✓ Keep consistent with VNet naming
    ✓ Avoid generic names like "gateway" or "vpn"
    
    Name Visibility:
    - Azure Portal: Virtual network gateways list
    - Used in VPN connection resources
    - Appears in monitoring and metrics
    - Referenced in routing configurations
    - Shown in network topology diagrams
    
    Name Constraints:
    - Length: 1-80 characters
    - Allowed: Alphanumeric, hyphen, underscore, period
    - Must start/end with alphanumeric or underscore
    - Case-insensitive but case-preserving
  EOT
  type        = string
  default     = ""
}

variable "location" {
  description = <<-EOT
    Azure region where the virtual network gateway will be deployed.
    
    CRITICAL: Must match the VNet's region
    Gateway can only be deployed in same region as the VNet it serves.
    
    Current Infrastructure:
    - Hub VNet region: "centralindia"
    - Hub VPN Gateway region: "centralindia" (must match)
    
    Example:
    ```hcl
    # VNet and gateway in same region
    module "hub_vnet" {
      source   = "../module-az-virtual-network"
      location = "centralindia"
      # ... config
    }
    
    module "vpn_gateway" {
      source   = "../module-az-virtual-network-gwy"
      location = "centralindia"  # Must match VNet
      # ... config
    }
    ```
    
    Multi-Region Considerations:
    
    For disaster recovery:
    - Deploy separate VPN gateway in DR region
    - Connect to different on-premises device (if available)
    - Different VNet in DR region
    
    ```hcl
    # Primary
    module "primary_vpn" {
      location = "centralindia"
      gwysubnet = module.primary_vnet.gateway_subnet_id
    }
    
    # DR
    module "dr_vpn" {
      location = "southindia"
      gwysubnet = module.dr_vnet.gateway_subnet_id
    }
    ```
    
    Region Selection Criteria:
    ✓ Match VNet region (required)
    ✓ Proximity to on-premises (lower latency)
    ✓ VPN Gateway SKU availability in region
    ✓ Cost considerations (varies by region)
    ✓ Compliance and data residency requirements
  EOT
  type        = string
  default     = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group where the virtual network gateway will be created.
    
    Best Practice: Same resource group as the VNet
    - Keeps network resources together
    - Simplifies management and RBAC
    - Easier to track costs
    - Clear ownership and lifecycle
    
    Current Infrastructure:
    - Hub VNet RG: "jc-default-hub-rg"
    - Hub VPN Gateway RG: "jc-default-hub-rg" (same)
    
    Example:
    ```hcl
    # Create hub resource group
    module "hub_rg" {
      source   = "../module-az-resource-group"
      name     = "jc-default-hub-rg"
      location = var.location
    }
    
    # Create VNet in hub RG
    module "hub_vnet" {
      source        = "../module-az-virtual-network"
      resourcegroup = module.hub_rg.name
      # ... config
    }
    
    # Create VPN gateway in same RG
    module "vpn_gateway" {
      source        = "../module-az-virtual-network-gwy"
      resourcegroup = module.hub_rg.name  # Same as VNet
      # ... config
    }
    ```
    
    Access Control:
    Resource group RBAC controls gateway management:
    - Network Contributor: Manage gateway configuration
    - Reader: View gateway settings
    - Owner: Full control including RBAC
    
    Cost Tracking:
    - Gateway costs attributed to resource group
    - Easy to track hub networking costs
    - Simplifies chargeback/showback
    
    Lifecycle:
    - Deleting RG deletes gateway (30-45 min)
    - VPN connections break when gateway deleted
    - Plan carefully before RG deletion
    - Gateway must be deleted before VNet can be deleted
  EOT
  type        = string
  default     = ""
}

variable "gwysubnet" {
  description = <<-EOT
    Resource ID of the GatewaySubnet where the VPN gateway will be deployed.
    
    CRITICAL Requirements:
    1. Subnet MUST be named exactly "GatewaySubnet"
    2. Minimum size: /29 (8 IP addresses)
    3. Recommended size: /27 (32 IPs) or /26 (64 IPs)
    4. No NSG should be attached to GatewaySubnet
    5. No resources except gateway can be in this subnet
    
    Format:
    /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/virtualNetworks/{vnet}/subnets/GatewaySubnet
    
    Current Infrastructure:
    Hub VNet GatewaySubnet:
    - Name: GatewaySubnet (exact name required)
    - CIDR: 10.55.80.0/20 (4,096 IPs - ample space)
    - Purpose: VPN Gateway deployment only
    
    Subnet Size Recommendations:
    
    /29 (8 IPs) - Minimum:
    - Single gateway instance
    - Basic requirements only
    - No room for growth
    - Not recommended for production
    
    /28 (16 IPs) - Small:
    - Single gateway
    - Some room for features
    - Suitable for dev/test
    - Limited future growth
    
    /27 (32 IPs) - Recommended:
    - Active-active gateway (2 instances)
    - Additional features (P2S, etc.)
    - Room for future enhancements
    - Good for production
    
    /26 (64 IPs) - Large:
    - Multiple connections
    - ExpressRoute coexistence
    - Maximum flexibility
    - Best for enterprise
    
    /20 (4,096 IPs) - This infrastructure:
    - Very large allocation
    - Plenty of room for growth
    - Can add multiple gateways
    - Future-proof
    
    Creating GatewaySubnet:
    ```hcl
    # In subnet module configuration
    subnet_map = {
      GatewaySubnet = {
        cidr_block = "10.55.80.0/20"
        is_nsg     = false  # Never attach NSG to GatewaySubnet
        delegation = {}
        service_endpoints = []
      }
    }
    ```
    
    Obtaining Subnet ID:
    ```hcl
    # From subnet module output
    module "hub_subnet" {
      source   = "../module-az-subnet"
      vnetname = module.hub_vnet.name
      subnet_map = var.hub_subnet_map
    }
    
    # Reference in VPN gateway
    module "vpn_gateway" {
      source    = "../module-az-virtual-network-gwy"
      gwysubnet = module.hub_subnet.subnet_out["GatewaySubnet"].id
      # ... config
    }
    ```
    
    Verification:
    ```bash
    # Check if GatewaySubnet exists
    az network vnet subnet show \
      --resource-group jc-default-hub-rg \
      --vnet-name jc-default-hub-vnet \
      --name GatewaySubnet \
      --query "{Name:name, AddressPrefix:addressPrefix, NSG:networkSecurityGroup}" \
      --output table
    
    # Should show:
    # Name            AddressPrefix    NSG
    # GatewaySubnet   10.55.80.0/20    None
    
    # NSG should be None (no NSG attached)
    ```
    
    Common Mistakes:
    ✗ Wrong subnet name (must be exactly "GatewaySubnet")
    ✗ Attaching NSG to GatewaySubnet (blocks gateway traffic)
    ✗ Subnet too small (minimum /29, recommend /27+)
    ✗ Deploying other resources in GatewaySubnet
    ✗ Using subnet in different VNet
    
    Troubleshooting:
    
    Error: "Subnet 'gateway-subnet' not found"
    - Subnet must be named exactly "GatewaySubnet" (case-sensitive)
    - Check: az network vnet subnet list --vnet-name {vnet}
    
    Error: "Subnet too small"
    - Minimum /29 required
    - Expand subnet or recreate with larger CIDR
    - Plan for /27 or larger in production
    
    Error: "NSG attached to GatewaySubnet"
    - Remove NSG from GatewaySubnet
    - Gateway needs unrestricted network access
    - Azure manages gateway traffic security
  EOT
  type        = string
  default     = ""
}

variable "vpn_gwy_pip" {
  description = <<-EOT
    Resource ID of the public IP address for the VPN gateway.
    
    The public IP is the gateway's internet-facing address that:
    - On-premises VPN device connects to
    - Serves as VPN tunnel endpoint
    - Receives IKE/IPsec traffic
    
    Format:
    /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/publicIPAddresses/{name}
    
    Public IP Requirements:
    1. SKU: Standard (Basic not supported for VPN gateway)
    2. Allocation: Static (Dynamic not recommended)
    3. IP Version: IPv4
    4. Same region as VPN gateway
    
    Creating Public IP:
    ```hcl
    # Create public IP for VPN gateway
    module "vpn_gwy_pip" {
      source        = "../module-az-public-ip"
      name          = "jc-default-hub-vpn-gwy-pip"
      location      = var.location
      resourcegroup = module.hub_rg.name
      sku           = "Standard"  # Required for VPN gateway
      sku_tier      = "Regional"
      zone          = []  # No zone for basic VPN gateway
      tags          = local.common_tags
    }
    
    # Use in VPN gateway
    module "vpn_gateway" {
      source       = "../module-az-virtual-network-gwy"
      vpn_gwy_pip  = module.vpn_gwy_pip.id
      # ... config
    }
    ```
    
    Public IP Assignment:
    - IP assigned when gateway is created
    - IP remains same for gateway lifetime
    - IP changes if gateway is deleted and recreated
    - Document IP for on-premises team
    
    Communicating IP to On-Premises:
    After gateway deployment:
    ```bash
    # Get assigned public IP
    az network public-ip show \
      --resource-group jc-default-hub-rg \
      --name jc-default-hub-vpn-gwy-pip \
      --query ipAddress -o tsv
    
    # Example output: 20.193.146.25
    
    # Provide this IP to on-premises network team
    # They configure it as remote peer in their VPN device
    ```
    
    On-Premises VPN Device Configuration:
    On-premises device needs:
    - Remote peer IP: {this public IP}
    - Pre-shared key: {agreed secret}
    - IKE version: IKEv2
    - Encryption: AES-256
    - Routing: Static or BGP
    
    IP Address Stability:
    ✓ Static IP persists across gateway restarts
    ✓ IP persists during configuration changes
    ✓ IP persists during maintenance windows
    
    ✗ IP changes if gateway deleted
    ✗ IP changes if public IP resource deleted
    ✗ Must update on-premises config if IP changes
    
    Monitoring Public IP:
    ```bash
    # Check IP allocation status
    az network public-ip show \
      --ids {pip_id} \
      --query "{Name:name, IP:ipAddress, Allocation:publicIPAllocationMethod, SKU:sku.name}" \
      --output table
    
    # Should show:
    # Name                         IP              Allocation  SKU
    # jc-default-hub-vpn-gwy-pip  20.193.146.25   Static      Standard
    ```
    
    DDoS Protection:
    - Standard SKU includes Basic DDoS protection (free)
    - For production, consider DDoS Protection Standard
    - Protects against large-scale DDoS attacks
    - Additional cost but better protection
    
    Active-Active Configuration:
    For HA VPN gateway with active-active:
    - Need TWO public IPs
    - Each gateway instance has own IP
    - On-premises connects to both
    - Automatic failover between IPs
    
    ```hcl
    # Active-active requires 2 public IPs
    module "vpn_pip_1" {
      name = "jc-hub-vpn-pip-1"
      # ... config
    }
    
    module "vpn_pip_2" {
      name = "jc-hub-vpn-pip-2"
      # ... config
    }
    
    # Gateway configured with both IPs
    # Not shown in basic module (single IP)
    ```
    
    Firewall Considerations:
    Public IP needs to allow inbound:
    - UDP 500 (IKE)
    - UDP 4500 (NAT-T)
    - ESP (IP Protocol 50)
    
    Azure automatically allows these for VPN gateway
    No NSG rules needed on public IP
    
    Cost:
    - Standard Public IP: ~$4/month
    - Data transfer (egress): Per GB charges
    - Free: Data transfer into Azure (ingress)
    
    Verification:
    ```bash
    # Verify public IP assigned to gateway
    az network vnet-gateway show \
      --resource-group jc-default-hub-rg \
      --name jc-default-hub-vnetgwy \
      --query "ipConfigurations[0].publicIpAddress.id" \
      --output tsv
    
    # Should match vpn_gwy_pip variable
    ```
  EOT
  type        = string
  default     = ""
}