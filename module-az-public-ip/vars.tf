# ==========================================
# Public IP Address Configuration Variables
# ==========================================
# This module creates an Azure Public IP address for services that require
# internet-facing connectivity.
#
# Public IP Usage in Infrastructure:
# 1. Application Gateway:
#    - Entry point for all inbound HTTPS traffic
#    - Users connect to: *.enftbazudev.jaspercolin.com
#    - Static IP for DNS A record configuration
#
# 2. Azure Firewall:
#    - Source NAT (SNAT) for AKS outbound traffic
#    - All spoke egress appears from this IP
#    - Used for external service whitelisting
#
# 3. Azure Firewall Management:
#    - Separate management plane connectivity
#    - Required for Basic SKU firewall
#    - Control plane communication
#
# 4. VPN Gateway:
#    - On-premises connectivity endpoint
#    - Site-to-site VPN termination
#    - Static IP for on-premises gateway configuration
#
# 5. Azure Bastion:
#    - Secure RDP/SSH connectivity
#    - Browser-based access to VMs
#    - No direct VM public IPs needed
#
# 6. Virtual Machines (optional):
#    - SonarQube VM: Developer access
#    - Vault VM: Application secrets access
#    - Generally avoided for security
#
# Public IP Characteristics:
# - Static: IP address never changes (recommended)
# - Dynamic: IP may change when resource is stopped/started
# - Standard SKU: Required for zone redundancy and advanced features
# - Basic SKU: Legacy, limited features
# - IPv4 only (IPv6 available separately)
#
# SKU Comparison:
# Standard SKU:
# - Static allocation only
# - Zone-redundant by default
# - Secure by default (closed to inbound)
# - Required for Standard Load Balancer
# - Required for Application Gateway v2
# - Higher SLA (99.99%)
#
# Basic SKU:
# - Static or dynamic allocation
# - No zone redundancy
# - Open by default
# - Being deprecated
# - Not recommended for new deployments
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the public IP address.
    
    Naming Convention:
    - Format: "<resource>-public-ip" or "<resource>-pip"
    - Should indicate the associated resource
    
    Examples:
    - "jc-dev-appgw-public-ip": Application Gateway
    - "jc-default-hub-hub-firewall-public-ip": Firewall
    - "jc-default-hub-bastion-public-ip": Bastion
    - "jc-default-hub-vpn-gwy-pip": VPN Gateway
    
    Best Practices:
    - Include resource purpose in name
    - Include environment if applicable
    - Use consistent naming pattern
    - Keep names descriptive but concise
  EOT
  type        = string
  default     = ""
}

variable "location" {
  description = <<-EOT
    Azure region where the public IP will be created.
    
    Must match the location of the resource using this public IP.
    
    Examples:
    - Application Gateway in centralindia → Public IP in centralindia
    - Firewall in centralindia → Public IP in centralindia
    
    Cross-region public IPs are not supported.
    Public IP must be in the same region as the associated resource.
  EOT
  type        = string
  default     = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group name where the public IP will be created.
    
    Best Practice:
    - Create public IP in same resource group as associated resource
    - Example: Firewall and firewall public IP in hub-rg
    - Enables cleanup of all related resources together
    
    Can be in different resource group if needed for organization,
    but generally kept together for lifecycle management.
  EOT
  type        = string
  default     = ""
}

variable "sku" {
  description = <<-EOT
    Public IP address SKU.
    
    Options:
    - Standard: Recommended for all production deployments
    - Basic: Legacy, being deprecated
    
    Standard SKU Features:
    - Static allocation (IP never changes)
    - Zone redundancy support
    - Secure by default (closed to inbound)
    - Compatible with Standard resources
    - 99.99% SLA
    - Required for: App Gateway v2, Standard LB, Firewall
    
    Basic SKU (Not Recommended):
    - Dynamic or static allocation
    - No zone redundancy
    - Open by default (security risk)
    - Lower SLA
    - Being phased out by Microsoft
    
    Current Infrastructure: Standard (all resources)
    
    Migration Note:
    - Cannot change SKU after creation
    - To upgrade Basic → Standard: Delete and recreate
    - Plan accordingly for production
  EOT
  type        = string
  default     = ""
}

variable "sku_tier" {
  description = <<-EOT
    Public IP address SKU tier.
    
    Options:
    - Regional: IP resides in single region
    - Global: IP can be used across regions (Front Door only)
    
    Regional Tier (Default):
    - Most common use case
    - IP belongs to specific region
    - Used by regional resources (App Gateway, Firewall, VPN)
    - Lower cost
    
    Global Tier:
    - Only for Azure Front Door Standard/Premium
    - IP can route to multiple regions
    - Higher availability
    - Higher cost
    
    Current Infrastructure: Regional (all resources)
    
    Use Global only when:
    - Using Azure Front Door Premium
    - Need cross-region failover at IP level
    - Willing to pay premium pricing
  EOT
  type        = string
  default     = ""
}

variable "tags" {
  description = "Map of tags for resource organization, cost tracking, and governance"
  type        = map(string)
  default     = {}
}

variable "zone" {
  description = <<-EOT
    List of availability zones for zone-redundant deployment.
    
    Options:
    - [] (empty): No zone redundancy (zone-regional)
    - ["1"]: Deploy in zone 1 only (zonal)
    - ["1", "2", "3"]: Zone-redundant across all zones
    
    Zone-Redundant Benefits:
    - Higher availability (99.99% SLA)
    - Protection against datacenter failures
    - Automatic failover between zones
    - No additional configuration needed
    
    Zone Selection:
    - Empty []: Used for resources without zone support
    - Single zone ["1"]: Pin to specific zone (co-location)
    - Multiple zones ["1", "2", "3"]: Maximum availability
    
    Infrastructure Usage:
    - Application Gateway: ["1", "2", "3"] (zone-redundant)
    - Firewall: ["1", "2", "3"] (zone-redundant)
    - Bastion: [] (no zone support currently)
    - VPN Gateway: [] (no zone support)
    
    Requirements:
    - Standard SKU required for zone support
    - Not all regions support all zones
    - Associated resource must also support zones
    
    Cost Consideration:
    - Zone-redundant may have slightly higher cost
    - Worth it for production workloads
    - Consider for critical infrastructure
    
    Example Configurations:
    - Production App Gateway: zone = ["1", "2", "3"]
    - Dev/Test Firewall: zone = []
    - Bastion (no support): zone = []
  EOT
  type        = list(string)
}