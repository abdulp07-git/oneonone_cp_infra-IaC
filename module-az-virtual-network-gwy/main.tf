# ==========================================
# Azure Virtual Network Gateway (VPN Gateway)
# ==========================================
# Creates a VPN gateway for site-to-site connectivity between
# Azure and on-premises networks over IPsec/IKE tunnels.
#
# Deployment Time: 30-45 minutes
# This is normal and cannot be accelerated
# Azure provisions gateway VMs and networking in the background
#
# What This Gateway Enables:
# - Site-to-Site (S2S) VPN to on-premises
# - Gateway transit for spoke VNets
# - Encrypted communication over internet
# - Multiple concurrent connections
# - Automatic failover and redundancy
# ==========================================

resource "azurerm_virtual_network_gateway" "vpn-gwy" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resourcegroup

  # Gateway type: VPN (not ExpressRoute)
  type                = "Vpn"
  # VPN type: RouteBased (required for IKEv2, multiple connections)
  vpn_type            = "RouteBased"
  # Single instance (not active-active)
  active_active       = false
  # Static routing (no BGP)
  enable_bgp          = false
  # Gateway SKU: VpnGw1 (Basic tier)
  # VpnGw1: 650 Mbps, 30 tunnels, ~$140/month
  # VpnGw2: 1 Gbps, 30 tunnels, ~$360/month
  # VpnGw3: 1.25 Gbps, 30 tunnels, ~$1,150/month
  sku                 = "VpnGw1"
  ip_configuration {
    name                            = "vpngw-ipconf"
    public_ip_address_id            = var.vpn_gwy_pip
    private_ip_address_allocation   = "Dynamic"
    subnet_id                       = var.gwysubnet
  }
}

# ==========================================
# Post-Creation Steps
# ==========================================
# After gateway creation (30-45 minutes):
#
# 1. Create Local Network Gateway (on-prem representation)
# 2. Create VPN Connection (links the two)
# 3. Configure on-premises VPN device
# 4. Verify tunnel establishment
# 5. Test connectivity
# ==========================================