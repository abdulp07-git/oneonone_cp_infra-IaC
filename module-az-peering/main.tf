# ==========================================
# VNet Peering Module
# ==========================================
# This module establishes VNet peering connections for hub-spoke architecture.
#
# VNet Peering Overview:
# - Connects two VNets for private communication
# - Traffic uses Azure backbone (encrypted, low latency)
# - No bandwidth limits or extra charges within region
# - Regional peering: VNets in same region
# - Global peering: VNets in different regions (additional charges)
#
# Hub-Spoke Peering Strategy:
# This infrastructure requires BILATERAL peering (both directions):
#
# 1. Hub ↔ Dev Spoke (2 peering resources):
#    a) Hub → Dev: Gateway transit enabled, forwarded traffic allowed
#    b) Dev → Hub: Uses remote gateway, forwarded traffic allowed
#
# 2. Hub ↔ UAT Spoke (2 peering resources):
#    a) Hub → UAT: Gateway transit enabled, forwarded traffic allowed
#    b) UAT → Hub: Uses remote gateway, forwarded traffic allowed
#
# 3. Dev Spoke ↔ Common (2 peering resources):
#    a) Dev → Common: Direct peering, no gateway
#    b) Common → Dev: Direct peering, no gateway
#
# 4. UAT Spoke ↔ Common (2 peering resources):
#    a) UAT → Common: Direct peering, no gateway
#    b) Common → UAT: Direct peering, no gateway
#
# 5. Dev Spoke ↔ VMSS (2 peering resources):
#    a) Dev → VMSS: Direct peering for CI/CD access
#    b) VMSS → Dev: Direct peering for CI/CD access
#
# 6. UAT Spoke ↔ VMSS (2 peering resources):
#    a) UAT → VMSS: Direct peering for CI/CD access
#    b) VMSS → UAT: Direct peering for CI/CD access
#
# Peering Properties Configuration:
#
# Hub → Spoke:
# - allow_virtual_network_access = true: Enable connectivity
# - allow_forwarded_traffic = true: Hub firewall can forward to spoke
# - allow_gateway_transit = true: Share hub VPN gateway with spoke
# - use_remote_gateways = false: Hub doesn't use spoke gateway
#
# Spoke → Hub:
# - allow_virtual_network_access = true: Enable connectivity
# - allow_forwarded_traffic = true: Spoke can send to hub firewall
# - allow_gateway_transit = false: Spoke doesn't provide gateway
# - use_remote_gateways = true: Spoke uses hub VPN gateway
#
# Spoke → Common/VMSS:
# - allow_virtual_network_access = true: Enable connectivity
# - allow_forwarded_traffic = true: Allow traffic flow
# - allow_gateway_transit = false: No gateway sharing
# - use_remote_gateways = false: No gateway usage
#
# Traffic Flow Examples:
#
# 1. Spoke VM → Internet:
#    VM → UDR (0.0.0.0/0) → Hub Firewall → Internet
#    Requires: Spoke → Hub peering with forwarded traffic
#
# 2. Spoke VM → On-Premises:
#    VM → Hub Peering → Hub VPN Gateway → On-Premises
#    Requires: Spoke → Hub peering with use_remote_gateways
#
# 3. Spoke VM → Common SonarQube:
#    VM → Direct Peering → SonarQube VM
#    Requires: Spoke ↔ Common bilateral peering
#
# 4. Build Agent (VMSS) → AKS:
#    VMSS → Spoke Peering → AKS Private Endpoint
#    Requires: VMSS ↔ Spoke bilateral peering
#
# Non-Transitive Routing:
# - Spoke A CANNOT reach Spoke B directly
# - Must route through hub (via firewall or NVA)
# - Requires UDR in spoke A pointing to hub firewall
# - Firewall forwards to spoke B (if rules allow)
#
# Peering States:
# - Connected: Peering established and functional
# - Disconnected: Configuration issue or VNet deleted
# - Initiated: Waiting for remote peering acceptance (cross-subscription)
#
# Best Practices:
# - Always create bilateral peering (both directions)
# - Use consistent naming convention
# - Document peering purpose in tags
# - Monitor peering state in Azure portal
# - Test connectivity after peering creation
# ==========================================

resource "azurerm_virtual_network_peering" "peering" {
  name                      = var.name
  resource_group_name       = var.resourcegroup
  virtual_network_name      = var.vnetname
  remote_virtual_network_id = var.remotevnetid

  # ==========================================
  # Basic Connectivity
  # ==========================================
  # Enables private IP connectivity between VNets
  # Should always be true for active peering

  allow_virtual_network_access = var.allow_virtual_network_access

  # ==========================================
  # Forwarded Traffic
  # ==========================================
  # Allows traffic forwarded by NVA/firewall in remote VNet
  # Essential for hub-spoke with centralized firewall

  allow_forwarded_traffic      = var.allow_forwarded_traffic

  # ==========================================
  # Gateway Transit (Hub to Spoke)
  # ==========================================
  # Local VNet shares its gateway with remote VNet
  # Hub sets true, spoke sets false
  # Enables spoke access to on-premises via hub gateway

  allow_gateway_transit        = var.allow_gateway_transit
  # ==========================================
  # Use Remote Gateways (Spoke to Hub)
  # ==========================================
  # Local VNet uses remote VNet's gateway
  # Spoke sets true, hub sets false
  # Requires hub gateway to exist before peering
  # Cannot be true if local VNet has its own gateway
  use_remote_gateways          = var.use_remote_gateways
}