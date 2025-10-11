# ==========================================
# API Management Outputs
# ==========================================
# These outputs provide essential APIM information needed by:
# - API module for creating APIs within this APIM instance
# - Application Gateway for backend pool configuration
# - Monitoring and logging integrations
# - DNS configuration for custom domains

# ==========================================
# APIM Instance Name
# ==========================================
# Used by child modules (API, API operations, policies) to reference
# this APIM instance when creating APIs and configuring policies

output "apim-name" {

  description = <<-EOT
    Name of the API Management instance.
    
    Used by:
    - module-az-api: Creates APIs within this APIM instance
    - module-az-api-operation: Defines operations for APIs
    - module-az-api-operation-policy: Attaches policies to operations
    - Monitoring tools for metrics and logging
  EOT
  value = azurerm_api_management.apim.name
}

# ==========================================
# Gateway URL
# ==========================================
# The default gateway URL for API access
# Note: Custom domains override this for production use

output "gateway-url" {
  description = <<-EOT
    Default gateway URL of the APIM instance.
    Format: https://<apim-name>.azure-api.net
    
    Usage:
    - Testing and development before custom domain setup
    - Health checks and monitoring endpoints
    - Internal API testing from within VNet
    
    Note: Production traffic uses custom domains configured in
    azurerm_api_management_custom_domain resource.
  EOT
  value = azurerm_api_management.apim.gateway_url
}

# ==========================================
# APIM Private IP Addresses
# ==========================================
# Private IP addresses assigned to APIM in the Internal VNet mode
# Critical for Application Gateway backend pool configuration
output "apim-pvt-ip" {
  description = <<-EOT
    List of private IP addresses assigned to APIM in Internal VNet mode.
    
    Used by:
    - Application Gateway: Backend pool configuration (FQDNs)
    - Network routing rules and firewall policies
    - Private DNS zone records (if custom DNS used)
    - Health probe configuration
    
    Example: ["10.55.64.5"]
    
    Note: In Internal mode, APIM is accessible only via these private IPs.
    External access requires Application Gateway or other reverse proxy.
  EOT
  value = azurerm_api_management.apim.private_ip_addresses
}
