# ==========================================
# Azure Firewall Module
# ==========================================
# This module creates an Azure Firewall that serves as the centralized
# egress point for all spoke network traffic in the hub-spoke architecture.
#
# Architecture Role:
# - Deployed in hub VNet (AzureFirewallSubnet)
# - Controls all outbound traffic from AKS clusters
# - Enforces security policies via network and application rules
# - Provides centralized logging and visibility
# - Single point of egress for all spoke environments
#
# Traffic Flow:
# AKS Pod (spoke) → UDR (0.0.0.0/0 → Firewall Private IP) →
# Azure Firewall → Rule Evaluation →
# Allowed: SNAT to Firewall Public IP → Internet
# Denied: Drop and log
#
# Rule Processing:
# 1. Network rules evaluated first (IP/port based)
# 2. Application rules evaluated second (FQDN based)
# 3. First matching rule action applied (Allow/Deny)
# 4. Default action: Deny (implicit deny all)
#
# DNS Proxy:
# - Firewall acts as DNS server for spoke networks
# - Enables FQDN-based filtering in network rules
# - Resolves DNS queries before applying rules
# - Prevents DNS tunneling attacks
#
# High Availability:
# - Single instance in Basic tier (no SLA)
# - Can enable zone redundancy in Standard/Premium
# - Active-Active configuration possible
#
# Integration Points:
# - UDR in spoke subnets (module-az-route-table)
# - Firewall rules (module-firewall-rule)
# - Logging to Log Analytics
# - Monitoring via Azure Monitor
# ==========================================

resource "azurerm_firewall" "firewall" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resourcegroup
  sku_name            = var.sku
  sku_tier            = var.sku_tier

  # ==========================================
  # DNS Proxy Configuration
  # ==========================================
  # Enables firewall to act as DNS proxy
  #
  # Benefits:
  # - FQDN filtering in network rules (e.g., *.microsoft.com)
  # - DNS query logging for visibility
  # - Protection against DNS-based attacks
  # - Consistent DNS resolution across spokes
  #
  # When enabled:
  # - AKS pods configured to use firewall IP as DNS
  # - Firewall forwards DNS to Azure DNS or custom DNS servers
  # - DNS responses cached for performance

  dns_proxy_enabled   = true
  # ==========================================
  # Data Plane IP Configuration
  # ==========================================
  # Primary configuration for data traffic
  #
  # Components:
  # - Subnet: AzureFirewallSubnet (dedicated subnet)
  # - Public IP: Used for SNAT (outbound NAT)
  # - Private IP: Automatically assigned, used by UDR
  #
  # All spoke traffic routes to this private IP
  # Firewall SNATs to public IP for internet egress
  ip_configuration {
    name                 = "fw-ip-config"
    subnet_id            = var.subnet
    public_ip_address_id = var.publicip
  }

# ==========================================
  # Management IP Configuration
  # ==========================================
  # Separate configuration for control plane traffic
  #
  # Required for:
  # - Basic SKU (always required)
  # - Forced tunneling scenarios (data plane to on-prem)
  #
  # Purpose:
  # - Azure platform communication
  # - Health monitoring
  # - Firewall updates
  # - Policy synchronization
  #
  # Separation ensures:
  # - Management connectivity even if data plane has issues
  # - Data traffic can be forced tunneled without breaking management
  # - Enhanced security boundary
    management_ip_configuration {
    name                  = "fw-mgmt-ip-config"
    subnet_id             = var.mngmnt_subnet
    public_ip_address_id  = var.mngmnt_pip
  }

  tags = var.tags
}