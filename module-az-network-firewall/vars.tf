# ==========================================
# Azure Firewall Configuration Variables
# ==========================================
# This module creates an Azure Firewall in the hub network that:
# - Controls all outbound traffic from AKS clusters in spoke networks
# - Enforces network and application rules for security
# - Provides centralized logging and monitoring
# - Enables DNS proxy for FQDN-based filtering
#
# Architecture Role:
# - Deployed in hub VNet (AzureFirewallSubnet)
# - All spoke AKS clusters route outbound traffic through this firewall
# - User Defined Routes (UDR) in spoke subnets force traffic to firewall
# - Firewall evaluates rules and forwards allowed traffic to internet
#
# Traffic Flow:
# AKS Pod → UDR (0.0.0.0/0) → Azure Firewall Private IP →
# Rule Evaluation → Allowed/Denied → Internet/Azure Services
#
# Rule Types:
# - Network Rules: IP-based filtering (protocols, ports, IPs)
# - Application Rules: FQDN-based filtering (URLs, domains)
#
# Firewall SKUs:
# - Basic: Cost-optimized, limited throughput (250 Mbps)
# - Standard: Production workloads, 30 Gbps, threat intelligence
# - Premium: Advanced threat protection, TLS inspection, IDPS
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the Azure Firewall instance.
    
    Example: "jc-default-hub-hub-firewall"
    
    The firewall is shared across all spoke environments,
    providing centralized egress control and monitoring.
  EOT
  type    = string
  default = ""
}

variable "location" {
  description = "Azure region for firewall deployment. Must match hub resource group location"
  type    = string
  default = ""
}

variable "resourcegroup" {
  description = "Hub resource group name where firewall will be deployed"
  type    = string
  default = ""
}

variable "sku" {
  description = <<-EOT
    Azure Firewall SKU name.
    
    Options:
    - AZFW_VNet: Standard/Premium firewall in VNet
    - AZFW_Hub: Firewall in Virtual WAN hub
    
    Use AZFW_VNet for hub-spoke architecture (this infrastructure).
  EOT
  type    = string
  default = ""
}

variable "sku_tier" {
  description = <<-EOT
    Azure Firewall SKU tier determining features and performance.
    
    Tiers:
    - Basic: 
      * Cost-optimized for small deployments
      * 250 Mbps throughput
      * Basic network/application rules
      * No threat intelligence
      * Recommended for: Dev/test environments
    
    - Standard:
      * Production-grade performance
      * 30 Gbps throughput
      * Full rule support
      * Threat intelligence (alert/deny mode)
      * Forced tunneling support
      * Recommended for: Production workloads
    
    - Premium:
      * Advanced security features
      * 30 Gbps throughput
      * TLS inspection (HTTPS decryption)
      * IDPS (Intrusion Detection/Prevention)
      * URL filtering
      * Web categories
      * Recommended for: High-security environments
    
    Current deployment: Basic (cost-optimized)
    Upgrade to Standard for production
  EOT
  type    = string
  default = ""
}

variable "subnet" {
  description = <<-EOT
    Resource ID of AzureFirewallSubnet.
    
    Requirements:
    - Must be named exactly "AzureFirewallSubnet" (case-sensitive)
    - Minimum /26 (64 addresses) for Basic/Standard
    - Minimum /25 (128 addresses) recommended for production
    - No other resources can be deployed in this subnet
    - No NSG can be attached to this subnet
    
    The firewall requires this dedicated subnet for:
    - Control plane management
    - Data plane processing
    - High availability (if configured)
  EOT
  type    = string
  default = ""
}

variable "publicip" {
  description = <<-EOT
    Resource ID of the firewall's public IP address.
    
    Requirements:
    - Standard SKU (not Basic)
    - Static allocation method
    - Should be zone-redundant if firewall uses zones
    
    Purpose:
    - Source NAT (SNAT) for outbound internet traffic
    - All AKS egress appears to originate from this IP
    - Used for external service whitelisting
    
    Security consideration:
    - UDR routes firewall PIP/32 to Internet (bypass firewall)
    - Prevents routing loop when firewall needs internet access
  EOT
  type    = string
  default = ""
}

variable "tags" {
  description = "Map of tags for resource organization, cost tracking, and governance"
  type        = map(string)
  default     = {}
}

variable "mngmnt_pip" {
  description = <<-EOT
    Resource ID of the management public IP address.
    
    Required for:
    - Basic SKU firewall (forced tunneling configuration)
    - Separates management traffic from data traffic
    
    Purpose:
    - Control plane communication with Azure
    - Firewall updates and management
    - Health monitoring
    
    Not required for:
    - Standard/Premium SKU (unless forced tunneling enabled)
  EOT
  type = string
}

variable "mngmnt_subnet" {
  description = <<-EOT
    Resource ID of AzureFirewallManagementSubnet.
    
    Required for:
    - Basic SKU firewall
    - Standard/Premium with forced tunneling
    
    Requirements:
    - Must be named exactly "AzureFirewallManagementSubnet"
    - Minimum /26 (64 addresses)
    - Separate from AzureFirewallSubnet
    - No NSG can be attached
    
    Purpose:
    - Dedicated management traffic path
    - Ensures firewall can communicate with Azure
    - Required when data traffic is forced tunneled
  EOT
  type = string
}