#https://learn.microsoft.com/en-us/azure/aks/outbound-rules-control-egress
#Refer Azure Global required network rules

# ==========================================
# Azure Firewall Rule Collection Module
# ==========================================
# This module creates network and application rule collections for Azure Firewall.
#
# IMPORTANT: CURRENT CONFIGURATION - ALLOW ALL TRAFFIC
# These rules currently allow ALL traffic (network and application) for:
# - Initial deployment and testing
# - Troubleshooting connectivity issues
# - Ensuring no legitimate traffic is blocked
#
# PRODUCTION READINESS:
# Before production deployment, these rules MUST be replaced with restrictive rules.
# See Azure AKS documentation for required firewall rules:
# https://learn.microsoft.com/en-us/azure/aks/outbound-rules-control-egress
#
# Required AKS Outbound Dependencies (examples):
# Network Rules:
# - Azure Monitor: 443/TCP to *.ods.opinsights.azure.com
# - Container Registry: 443/TCP to *.blob.core.windows.net
# - Time sync: 123/UDP to ntp.ubuntu.com
# - Azure APIs: 443/TCP to management.azure.com
#
# Application Rules:
# - Microsoft container registry: mcr.microsoft.com
# - Azure front door: *.cdn.mscr.io
# - Ubuntu updates: security.ubuntu.com, packages.microsoft.com
# - Certificate validation: *.digicert.com, *.verisign.com
#
# Rule Processing Logic:
# 1. Network rules evaluated first (Layer 3/4)
# 2. Application rules evaluated second (Layer 7)
# 3. First matching rule action applied (Allow/Deny)
# 4. If no rules match: Implicit deny (traffic dropped)
#
# Environment Isolation:
# - Each spoke has separate rule collection
# - Source subnet filtering prevents cross-environment traffic
# - Different priorities allow environment-specific policies
# ==========================================

# ==========================================
# Network Rule Collection
# ==========================================
# Layer 3/4 filtering based on IP addresses, ports, and protocols
#
# Current Configuration: ALLOW ALL
# - Allows all protocols (TCP, UDP, ICMP)
# - Allows all ports (*)
# - Allows all source IPs (*)
# - Allows all destination IPs (*)
#
# Purpose:
# - Ensures no network-level blocking during initial setup
# - Troubleshooting connectivity issues
# - Establishing baseline traffic patterns
#
# Production Configuration Should Include:
# - Specific Azure service IPs and ports
# - NTP servers for time synchronization
# - DNS servers (if not using Azure DNS)
# - Monitoring endpoints
# - Update servers

resource "azurerm_firewall_network_rule_collection" "networkrule" {
  name                = "NetRules-${var.env}"
  azure_firewall_name = var.fwname
  resource_group_name = var.resourcegroup
  priority            = var.priority
  action              = "Allow"

# ==========================================
  # Rule: Allow All Network Traffic
  # ==========================================
  # WARNING: This rule allows ALL network traffic
  # Replace with specific rules for production
  #
  # Current behavior:
  # - Any source IP can reach any destination IP
  # - On any port using any protocol
  # - No filtering or security enforcement

  rule {
    name = "allow-all-network-traffic"
    # Source: Any IP address
    # In production, set to source_subnet CIDR

    source_addresses = [
      "*"  # Allow from any source
    ]

    # Destination ports: All ports
    # In production, specify required ports (443, 123, 53, etc.)
    destination_ports = [
      "*"  # Allow all ports
    ]

    # Destination: Any IP address
    # In production, specify required Azure service IPs and FQDNs
    destination_addresses = [
      "*"  # Allow to any destination
    ]

    # Protocols: All protocols
    # In production, specify required protocols (typically TCP, UDP)
    protocols = [
      "TCP",
      "UDP",
      "ICMP"
    ]
  }
}

# ==========================================
# Application Rule Collection
# ==========================================
# Layer 7 filtering based on FQDNs and HTTP/HTTPS traffic
#
# Current Configuration: ALLOW ALL
# - Allows HTTP traffic to any FQDN
# - Allows HTTPS traffic to any FQDN
# - Allows custom port traffic (8080, 8443)
#
# Purpose:
# - Ensures no FQDN-based blocking during initial setup
# - Allows all web traffic for testing
# - Establishes baseline application dependencies
#
# Production Configuration Should Include:
# - Microsoft container registries (mcr.microsoft.com)
# - Azure front door endpoints (*.cdn.mscr.io)
# - Package repositories (packages.microsoft.com)
# - Certificate authorities (*.digicert.com)
# - Monitoring endpoints (*.ods.opinsights.azure.com)
# - Application-specific APIs and services

resource "azurerm_firewall_application_rule_collection" "applicationrule" {
  name                = "AppRules-${var.env}"
  azure_firewall_name = var.fwname
  resource_group_name = var.resourcegroup
  priority            = var.priority
  action              = "Allow"

  # ==========================================
  # Rule: Allow All HTTP Traffic
  # ==========================================
  # WARNING: Allows HTTP to any FQDN
  # Replace with specific FQDNs for production
  rule {
    name = "allow-all-http"

    source_addresses = [
      "*"  # Allow from any source
    ]

    target_fqdns = [
      "*"  # Allow to any FQDN
    ]

    protocol {
      port = "80"
      type = "Http"
    }
  }

    # ==========================================
  # Rule: Allow All HTTPS Traffic
  # ==========================================
  # WARNING: Allows HTTPS to any FQDN
  # Replace with specific FQDNs for production
  #
  # Common Required FQDNs:
  # - mcr.microsoft.com (Microsoft Container Registry)
  # - *.cdn.mscr.io (Azure CDN)
  # - management.azure.com (Azure Resource Manager)
  # - login.microsoftonline.com (Azure AD)
  # - packages.microsoft.com (Package repositories)
  # - security.ubuntu.com (Security updates)
  rule {
    name = "allow-all-https"

    source_addresses = [
      "*"  # Allow from any source
    ]

    target_fqdns = [
      "*"  # Allow to any FQDN
    ]

    protocol {
      port = "443"
      type = "Https"
    }
  }

  # ==========================================
  # Rule: Allow Custom HTTP Ports
  # ==========================================
  # Allows HTTP traffic on port 8080 (common alternative HTTP port)
  # Used by some applications and services
  rule {
    name = "allow-all-custom-ports"

    source_addresses = [
      "*"  # Allow from any source
    ]

    target_fqdns = [
      "*"  # Allow to any FQDN
    ]

    protocol {
      port = "8080"
      type = "Http"
    }
  }

# ==========================================
  # Rule: Allow Custom HTTPS Ports
  # ==========================================
  # Allows HTTPS traffic on port 8443 (common alternative HTTPS port)
  # Used by some applications and services
  rule {
    name = "allow-all-custom-https"

    source_addresses = [
      "*"  # Allow from any source
    ]

    target_fqdns = [
      "*"  # Allow to any FQDN
    ]

    protocol {
      port = "8443"
      type = "Https"
    }
  }
}

# ==========================================
# PRODUCTION READINESS CHECKLIST
# ==========================================
# Before deploying to production, complete these steps:
#
# 1. Document Required Endpoints:
#    - Audit AKS cluster outbound traffic
#    - Identify all required Azure services
#    - Document external dependencies
#    - Review application requirements
#
# 2. Create Restrictive Network Rules:
#    - Azure service tags (AzureMonitor, AzureContainerRegistry)
#    - Specific IP ranges for required services
#    - Required ports only (443, 123, 53)
#    - Specific protocols (TCP/UDP)
#
# 3. Create Restrictive Application Rules:
#    - Microsoft FQDNs (mcr.microsoft.com, *.azure.com)
#    - Ubuntu update servers (security.ubuntu.com)
#    - Certificate authorities (*.digicert.com)
#    - Application-specific FQDNs
#
# 4. Remove Wildcard Rules:
#    - Delete "allow-all-*" rules
#    - Replace with specific allow rules
#    - Test connectivity after each change
#    - Monitor firewall logs for denials
#
# 5. Enable Logging and Monitoring:
#    - Configure diagnostic settings
#    - Send logs to Log Analytics
#    - Create alerts for denied traffic
#    - Dashboard for firewall metrics
#
# 6. Test and Validate:
#    - Deploy to test environment first
#    - Verify all required connectivity works
#    - Check for blocked legitimate traffic
#    - Adjust rules as needed
#
# 7. Documentation:
#    - Document all rules and their purpose
#    - Maintain changelog of rule modifications
#    - Create runbook for adding new rules
#    - Define approval process for changes
# ==========================================