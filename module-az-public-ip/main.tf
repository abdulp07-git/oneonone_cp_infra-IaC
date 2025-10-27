# ==========================================
# Public IP Address Module
# ==========================================
# This module creates an Azure Public IP address for internet-facing services.
#
# Public IP Overview:
# - Provides internet routable IPv4 address
# - Enables inbound connectivity from internet
# - Enables outbound connectivity via SNAT
# - Can be static (recommended) or dynamic
# - Supports zone redundancy for high availability
#
# Static vs Dynamic Allocation:
#
# Static (Recommended):
# - IP address assigned immediately and never changes
# - Persists even when resource is stopped/deallocated
# - Required for DNS A record configuration
# - Required for external system whitelisting
# - Standard SKU is always static
# - Better for production workloads
#
# Dynamic (Not Recommended):
# - IP assigned when resource is started
# - May change when resource is stopped/started
# - Not suitable for DNS or whitelisting
# - Only available with Basic SKU
# - Being phased out
#
# Usage Patterns in This Infrastructure:
#
# 1. Application Gateway (Inbound):
#    - Public IP: *.enftbazudev.jaspercolin.com → App GW Public IP
#    - Users connect to this IP via DNS
#    - Zone-redundant for high availability
#    - Static allocation for DNS stability
#
# 2. Azure Firewall (Outbound):
#    - All AKS egress traffic SNAT to this IP
#    - External services see this IP as source
#    - Used for whitelisting AKS traffic
#    - Static for consistent identity
#
# 3. VPN Gateway (Site-to-Site):
#    - On-premises gateway connects to this IP
#    - IPSec tunnel endpoint
#    - Static required for on-premises config
#    - Critical for hybrid connectivity
#
# 4. Azure Bastion (Management):
#    - Secure RDP/SSH access point
#    - No VM public IPs needed
#    - Reduces attack surface
#
# Public IP Assignment:
# - Created before associating with resource
# - IP address allocated immediately (static)
# - Remains until explicitly deleted
# - Can be reassigned to different resource
#
# Zone Redundancy:
# - Public IP deployed across zones 1, 2, 3
# - Survives zone failures automatically
# - No manual failover required
# - Associated resource must also be zone-redundant
# - Higher availability (99.99% SLA)
#
# Security Considerations:
# - Standard SKU is "secure by default" (closed to inbound)
# - NSG or resource rules required to allow traffic
# - Reduces accidental exposure
# - Basic SKU is "open by default" (security risk)
#
# DNS Configuration:
# After public IP creation:
# 1. Note the IP address from output
# 2. Create DNS A record: *.domain.com → public IP
# 3. Wait for DNS propagation (TTL dependent)
# 4. Verify: nslookup *.domain.com
# 5. Test connectivity to service
#
# Cost:
# - Public IP has hourly charge
# - Zone-redundant may cost slightly more
# - Idle IPs still incur charges
# - Delete unused public IPs to save costs
#
# Monitoring:
# - Track inbound traffic (DDoS protection)
# - Monitor outbound SNAT port usage
# - Alert on high utilization
# - View in Azure Monitor metrics
# ==========================================

resource "azurerm_public_ip" "publicip" {
  name                = var.name
  resource_group_name = var.resourcegroup
  location            = var.location
  allocation_method   = "Static"
  sku                 = var.sku
  sku_tier            = var.sku_tier
  zones               = var.zone
  tags = var.tags
}