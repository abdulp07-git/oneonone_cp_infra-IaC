# ==========================================
# Route Table (UDR) Module
# ==========================================
# This module creates a User Defined Route (UDR) table that forces all
# AKS outbound traffic through the Azure Firewall in the hub network.
#
# Problem Statement:
# By default, AKS nodes have direct internet access via Azure's default routing.
# This bypasses centralized security controls and prevents:
# - Security policy enforcement
# - Traffic filtering and inspection
# - Centralized logging and monitoring
# - Compliance with zero-trust architecture
#
# Solution:
# Override default routing with UDR that directs all egress to Azure Firewall.
#
# Route Configuration:
# 1. Default Route (0.0.0.0/0 → Firewall):
#    - Catches all internet-bound traffic
#    - Next hop: VirtualAppliance (firewall)
#    - Firewall applies security rules
#    - SNAT to firewall public IP
#
# 2. Firewall Exception Route (Firewall Public IP → Internet):
#    - Prevents routing loop
#    - Allows firewall to reach internet directly
#    - More specific route (/32) takes precedence
#
# Routing Precedence:
# Azure evaluates routes in this order:
# 1. Most specific prefix match (e.g., /32 over /0)
# 2. Route source priority: UDR > BGP > System routes
# 3. Next hop type
#
# Traffic Flow Examples:
#
# 1. AKS Pod → External API (with UDR):
#    Pod (10.56.16.10) → Internet (8.8.8.8)
#    │
#    ├→ Routing table consulted
#    ├→ 0.0.0.0/0 matches (default route)
#    ├→ Next hop: VirtualAppliance (10.55.96.5)
#    │
#    ├→ Packet forwarded to firewall
#    ├→ Firewall evaluates rules
#    ├→ If allowed: SNAT to firewall public IP
#    └→ Forward to internet
#
# 2. Firewall → Internet (with exception route):
#    Firewall → External service
#    │
#    ├→ Routing table consulted
#    ├→ Destination: Firewall public IP/32
#    ├→ Matches specific /32 route (not 0.0.0.0/0)
#    ├→ Next hop: Internet (direct)
#    └→ No loop, firewall can function
#
# 3. AKS Pod → Azure Service:
#    Pod → Azure Storage (service endpoint enabled)
#    │
#    ├→ Service endpoint takes precedence
#    ├→ Traffic goes directly to Azure backbone
#    └→ Bypasses firewall (optimal for Azure services)
#
# Routing Loop Prevention:
# Without firewall exception route:
# Firewall → Internet
#    │
#    ├→ Matches 0.0.0.0/0 route
#    ├→ Next hop: VirtualAppliance (itself)
#    ├→ Packet routes back to firewall
#    └→ LOOP! Firewall cannot reach internet
#
# With firewall exception route:
# Firewall → Internet
#    │
#    ├→ Matches firewall IP/32 route (more specific)
#    ├→ Next hop: Internet (direct)
#    └→ No loop, normal operation
#
# AKS Network Requirements:
# AKS requires outbound connectivity for:
# - Azure APIs (management plane)
# - Container registry (image pull)
# - Monitoring endpoints
# - Certificate validation
# - Time synchronization
# - Package updates
#
# All these requirements satisfied via firewall with proper rules.
#
# Troubleshooting:
# If AKS pods cannot reach internet:
# 1. Verify route table associated with AKS subnet
# 2. Check firewall private IP is correct
# 3. Verify firewall rules allow required traffic
# 4. Check firewall health and status
# 5. Verify no NSG blocking traffic
# 6. Test connectivity from AKS node (not just pod)
# ==========================================

# ==========================================
# Route Table Resource
# ==========================================
# Creates the route table with two custom routes

resource "azurerm_route_table" "route" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resourcegroup

# ==========================================
  # Route 1: Default Route (All Internet Traffic)
  # ==========================================
  # Destination: 0.0.0.0/0 (all internet destinations)
  # Next hop type: VirtualAppliance (Azure Firewall)
  # Next hop IP: Firewall private IP
  #
  # Effect:
  # - All outbound traffic matches this route
  # - Traffic directed to firewall for inspection
  # - Firewall applies security policies
  # - Allowed traffic is SNAT'd and forwarded
  #
  # Next Hop Type Options:
  # - VirtualAppliance: NVA or Azure Firewall (this case)
  # - VirtualNetworkGateway: VPN or ExpressRoute gateway
  # - VnetLocal: Stay within VNet
  # - Internet: Direct internet egress
  # - None: Drop traffic (black hole)

  route {
    name           = "route-internal"
    address_prefix = "0.0.0.0/0"
    next_hop_type  = "VirtualAppliance"
    next_hop_in_ip_address = var.fwprivateip
  }

# ==========================================
  # Route 2: Firewall Exception (Prevent Loop)
  # ==========================================
  # Destination: Firewall public IP/32 (single IP)
  # Next hop type: Internet (direct egress)
  #
  # Effect:
  # - Firewall's own traffic to its public IP goes direct
  # - Prevents routing loop
  # - More specific route (/32) wins over default (/0)
  # - Essential for firewall operation
  #
  # Why /32:
  # - Targets only firewall public IP
  # - No other traffic gets exception
  # - Most specific prefix wins in routing
  #
  # Routing Precedence:
  # 1. Firewall tries to reach its public IP
  # 2. Two routes match: /32 and /0
  # 3. /32 is more specific (wins)
  # 4. Next hop: Internet (no loop)

  route {
    name           = "route-internet"
    address_prefix = var.fwpublicip
    next_hop_type  = "Internet"
  }

   tags  = var.tags
}

# ==========================================
# Route Table to Subnet Association
# ==========================================
# Associates the route table with the AKS subnet
#
# Effect:
# - All resources in AKS subnet use these routes
# - Includes AKS nodes and all pods
# - Overrides Azure's default routing
# - Cannot be bypassed by resources in subnet
#
# Association Rules:
# - One route table per subnet
# - Subnet can have only one route table
# - Multiple subnets can share one route table
# - Association can be changed/removed
#
# Impact of Association:
# - Immediate effect (applies to existing traffic)
# - May cause brief connectivity interruption
# - Test in non-production first
# - Monitor firewall logs after association

resource "azurerm_subnet_route_table_association" "route-table-association" {
  subnet_id      = var.subnetid
  route_table_id = azurerm_route_table.route.id
}
