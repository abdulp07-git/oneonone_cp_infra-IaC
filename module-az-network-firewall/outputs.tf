# ==========================================
# Azure Firewall Outputs
# ==========================================
# These outputs provide essential firewall information for:
# - UDR configuration in spoke networks
# - Firewall rule creation
# - Monitoring and diagnostics

# ==========================================
# Firewall Private IP Address
# ==========================================

output "privateip" {
  description = <<-EOT
    Private IP address of the Azure Firewall.
    
    Used by:
    - module-az-route-table: UDR next hop for 0.0.0.0/0 route
    - Forces all spoke outbound traffic through firewall
    - AKS pods route internet traffic to this IP
    
    Routing Configuration:
    1. UDR in AKS subnet:
       - Destination: 0.0.0.0/0 (default route)
       - Next hop: VirtualAppliance
       - Next hop IP: This private IP (e.g., 10.55.96.5)
    
    2. Traffic flow:
       - AKS pod wants to reach internet
       - Routing table consulted
       - 0.0.0.0/0 matches, next hop is firewall private IP
       - Packet sent to firewall
       - Firewall evaluates rules
       - If allowed: SNAT to firewall public IP and forward
       - If denied: Drop packet and log
    
    DNS Configuration:
    - Can be used as DNS server IP (if DNS proxy enabled)
    - AKS pods send DNS queries to firewall
    - Firewall resolves and caches responses
    
    Format: Single IP address (e.g., "10.55.96.5")
    
    Note: IP is dynamically assigned from AzureFirewallSubnet
  EOT
  value = azurerm_firewall.firewall.ip_configuration[0].private_ip_address
}

# ==========================================
# Firewall Name
# ==========================================

output "name" {
  description = <<-EOT
    Name of the Azure Firewall instance.
    
    Used by:
    - module-firewall-rule: Create network and application rule collections
    - Links rules to this specific firewall instance
    - Monitoring and log queries
    - Diagnostic settings configuration
    
    Rule Collection Creation:
    - Network rules: IP/port-based filtering
    - Application rules: FQDN-based filtering
    - Both reference this firewall name
    
    Monitoring:
    - Firewall logs query by firewall name
    - Metrics and alerts reference this resource
    - Azure Monitor dashboards filter by name
    
    Example: "jc-default-hub-hub-firewall"
    
    Rule collections are environment-specific:
    - NetRules-dev: Rules for dev spoke
    - NetRules-uat: Rules for uat spoke
    - AppRules-dev: Application rules for dev
    - AppRules-uat: Application rules for uat
  EOT
  value = azurerm_firewall.firewall.name
}


