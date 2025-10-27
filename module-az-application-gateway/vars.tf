
# ==========================================
# Application Gateway Configuration Variables
# ==========================================
# This module creates an Azure Application Gateway with WAF v2 that serves as:
# - The public entry point for all inbound traffic
# - Layer 7 load balancer with SSL termination
# - Web Application Firewall for security filtering
# - Integration point with APIM backend
#
# Traffic Flow:
# Internet → Application Gateway (WAF) → APIM (Internal) → 
# Nginx Ingress → AKS Services
#
# Key Features:
# - Zone redundancy for high availability
# - WAF protection against OWASP threats
# - SSL/TLS termination with custom certificates
# - Health probing to APIM backend
# - Connection draining for graceful shutdowns
# ==========================================

variable "name" {
  description = "Base name for Application Gateway resources. Used to construct names for gateway components (backend pools, listeners, etc.)"
  type    = string
  default = ""
}

variable "location" {
  description = "Azure region for Application Gateway deployment. Should match hub resource group location"
  type    = string
  default = ""
}

variable "zones" {
  description = <<-EOT
    Availability zones for Application Gateway deployment.
    Example: [1, 2, 3] for zone-redundant deployment
    
    Zone redundancy provides:
    - High availability across datacenter failures
    - 99.99% SLA for zone-redundant deployments
    - Automatic failover between zones
    
    Leave empty [] for non-zonal deployment (lower cost, reduced availability)
  EOT
  default = []
}

variable "identity" {
  description = <<-EOT
    User-assigned managed identity resource ID for Application Gateway.
    
    Required for:
    - Retrieving SSL certificates from Azure Key Vault
    - Accessing Key Vault without storing credentials
    
    The identity must have these Key Vault permissions:
    - Key Vault Secrets User (for certificate passwords)
    - Key Vault Certificate User (for certificates)
  EOT
  type    = string
}
variable "resourcegroup" {
  description = "Hub resource group name where Application Gateway will be deployed"
  type    = string
  default = ""
}

variable "sku_tier" {
  description = <<-EOT
    Application Gateway SKU tier.
    
    Options:
    - Standard_v2: Layer 7 load balancing without WAF
    - WAF_v2: Includes Web Application Firewall protection
    
    WAF_v2 is required for security filtering and OWASP protection.
    Recommended: WAF_v2 for all production environments
  EOT
  type    = string
  default = ""
}

variable "capacity" {
  description = <<-EOT
    Number of Application Gateway instances (for SKU v2).
    
    Capacity planning:
    - Minimum: 2 (for high availability)
    - Each instance handles ~100-200 Mbps
    - Auto-scaling can be configured separately
    
    Example: "2" for standard workload, "3+" for high traffic
  EOT
  type    = string
  default = ""
}

variable "apgw_subnet" {
  description = <<-EOT
    Dedicated subnet ID for Application Gateway deployment.
    
    Requirements:
    - Must be a dedicated subnet (no other resources)
    - Minimum /27 (32 addresses) for SKU v2
    - Recommended /24 (256 addresses) for production with auto-scaling
    - No NSG restrictions on required ports (65200-65535)
    - No UDR that breaks Azure infrastructure connectivity
  EOT
  type    = string
  default = ""
}

variable "appgw_publicip" {
  description = <<-EOT
    Public IP address resource ID for Application Gateway frontend.
    
    Requirements:
    - Standard SKU (Basic not supported for v2 gateway)
    - Static allocation method
    - Should be zone-redundant if gateway uses zones
    
    This IP is the entry point for all internet traffic.
  EOT
  type    = string
  default = ""
}

variable "cert_data" {
  description = <<-EOT
    Key Vault secret ID containing the SSL certificate for HTTPS listeners.
    
    Format: https://<vault-name>.vault.azure.net/secrets/<cert-name>/<version>
    
    The certificate:
    - Should be wildcard (*.domain.com) or multi-SAN
    - Must include all required hostnames in http_host_names
    - Stored securely in Azure Key Vault
    - Retrieved via managed identity (no credential exposure)
  EOT
  type    = string
  default = ""
}

variable "cert_password" {
  description = <<-EOT
    Password for the SSL certificate (if password-protected).
    
    Security best practices:
    - Store in Key Vault and retrieve via data source
    - Never hardcode in Terraform files or version control
    - Rotate regularly as part of certificate lifecycle
    
    Leave empty string "" if certificate has no password.
  EOT
  type    = string
  default = ""
}

variable "priority" {
  description = <<-EOT
    Priority for the routing rule (1-20000).
    Lower numbers = higher priority.
    
    Used when multiple routing rules exist to determine
    which rule processes the request first.
    
    Example: Set to 1 for default/primary routing rule
  EOT
  type    = string
  default = ""
}

variable "probepath" {
  description = <<-EOT
    HTTP path for backend health probe.
    
    Should point to a reliable health check endpoint that:
    - Returns 200-399 status codes when healthy
    - Responds quickly (within probe timeout)
    - Validates backend service availability
    
    Example: "/api/trial-and-demo/v1/health"
    
    Used to determine APIM backend health and route traffic accordingly.
  EOT
  type    = string
  default = ""
}

variable "probedomain" {
  description = <<-EOT
    Host header to use for health probe requests.
    
    Should be a valid custom domain configured in APIM.
    The probe sends requests to this domain to verify:
    - APIM is responding
    - Custom domain SSL is configured correctly
    - Backend services are reachable through APIM
    
    Example: "api-admin-dev.enftbazudev.jaspercolin.com"
  EOT
  type = string
  default = ""
}

variable "backendfqdns" {
  description = <<-EOT
    List of backend FQDNs (or IPs) for the APIM backend pool.
    
    In Internal APIM mode, use private IP addresses:
    - APIM private IPs from Internal VNet deployment
    - Multiple IPs for APIM Premium with zone redundancy
    
    Example: ["10.55.64.5"]
    
    The Application Gateway sends traffic to these addresses
    after WAF filtering and SSL termination.
  EOT
  type    = list(string)
  default = []
}

variable "http_host_names" {
  description = <<-EOT
    List of hostnames the HTTPS listener will accept.
    
    All domains that should route through this gateway:
    - Wildcard domains: ["*.enftbazudev.jaspercolin.com"]
    - Specific domains: ["api.domain.com", "admin.domain.com"]
    
    The SSL certificate must be valid for all these hostnames.
    Requests with non-matching host headers are rejected.
  EOT
  type    = list(string)
  default = []
}

# ==========================================
# Local Variables for Resource Naming
# ==========================================
# These locals create consistent names for Application Gateway components
# following Azure naming conventions and best practices
locals {
  backend_address_pool_name      = "${var.name}-beap"
  frontend_port_name             = "${var.name}-feport"
  frontend_ip_configuration_name = "${var.name}-feip"
  http_setting_name              = "${var.name}-be-htst"
  listener_name                  = "${var.name}-httpslstn"
  request_routing_rule_name      = "${var.name}-rqrt"
  redirect_configuration_name    = "${var.name}-rdrcfg"
  be-health-probe                = "be-health-probe"

  # Websocker Dev
  nginx-dev-backend-pool         = "${var.name}-nginx-dev-beap"
  nginx-dev-backend-settings     = "${var.name}-nginx-dev-be-htst"
  nginx-dev-probe_name           = "${var.name}-nginx-dev-probe"

  # Websocker UAT
  nginx-uat-backend-pool         = "${var.name}-nginx-uat-beap"
  nginx-uat-backend-settings     = "${var.name}-nginx-uat-be-htst"
  nginx-uat-probe_name           = "${var.name}-nginx-uat-probe"

  # Path map for dev and UAT
  nginx-path-map-name            = "${var.name}-nginx-dev-path-map"


}

variable "waf-policy-id" {
  description = <<-EOT
    Resource ID of the Web Application Firewall policy.
    
    The WAF policy defines:
    - OWASP rule set for common vulnerability protection
    - Custom rules for specific security requirements
    - Exclusions for false positives
    - Detection vs Prevention mode
    
    Created by module-az-waf and attached here for traffic filtering.
  EOT
  type = string
}

#######################################
# NEW: WebSocket/Nginx variables
variable "nginx_dev_ingress_ip" {
  type        = string
  description = "IP address of Nginx ingress controller"
  default     = ""
}

variable "websocket_host_name" {
  type        = string
  description = "Host name for WebSocket backend"
  default     = ""
}

variable "nginx_dev_probe_host" {
  type        = string
  description = "Host name for Nginx health probe"
  default     = ""
}

variable "nginx_dev_probe_path" {
  type        = string
  description = "Path for Nginx health probe"
  default     = "/api/trial-and-demo/v1/health"
}

variable "enable_websocket" {
  type        = bool
  description = "Enable WebSocket support with direct Nginx routing"
  default     = false
}


# UAT WebSocket variables (new)
variable "nginx_uat_ingress_ip" {
  type        = string
  description = "IP address of Nginx ingress controller for UAT"
  default     = ""
}

variable "websocket_uat_host_name" {
  type        = string
  description = "Host name for WebSocket backend - UAT"
  default     = ""
}

variable "nginx_uat_probe_host" {
  type        = string
  description = "Host name for Nginx health probe - UAT"
  default     = ""
}

variable "nginx_uat_probe_path" {
  type        = string
  description = "Path for Nginx health probe - UAT"
  default     = "/api/trial-and-demo/v1/health"
}

############## WEBSOCKET VARIABLE END HERE #############