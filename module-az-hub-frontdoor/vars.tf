# ==========================================
# Azure Front Door Hub Configuration Variables
# ==========================================
# This module creates the Azure Front Door profile and endpoint in the hub.
# The profile serves as the global entry point for content delivery.
# Origin groups and origins are configured in spoke modules.
#
# Azure Front Door Architecture:
# - Global CDN service with edge locations worldwide
# - SSL/TLS termination at edge
# - Caching and compression at edge locations
# - Private Link support for secure origin connections
# - WAF integration for application security
#
# Hub-Spoke Design:
# Hub (this module):
# - Creates Front Door profile (global configuration)
# - Creates Front Door endpoint (*.azurefd.net hostname)
#
# Spoke modules:
# - Create origin groups (load balancing configuration)
# - Create origins (storage accounts with Private Link)
# - Create routes (URL pattern to origin mapping)
# - Create rule sets (caching policies, header manipulation)
#
# Why Split Hub/Spoke:
# - Single Front Door profile serves multiple environments (dev, uat)
# - Each spoke has its own origin and route configuration
# - Centralized management in hub, distributed origins in spokes
# - Cost optimization: one Front Door serves all environments
# ==========================================

variable "resource_group_name" {
  description = <<-EOT
    Resource group where Front Door profile will be created.
    
    Typically the hub resource group (e.g., jc-default-hub-rg).
    Front Door is a global service but metadata is stored regionally.
  EOT
  type        = string
}

variable "location" {
  description = <<-EOT
    Azure region for Front Door metadata storage.
    
    Note: Front Door is a global service with worldwide edge locations.
    This location only determines where metadata is stored.
    Actual content delivery happens from global edge locations.
    
    Example: "centralindia"
  EOT
  type        = string
}

variable "frontdoor_profile_name" {
  description = <<-EOT
    Name of the Front Door profile (Azure CDN profile).
    
    This is the top-level Front Door resource that contains:
    - Endpoints (*.azurefd.net hostnames)
    - Origin groups (backend pool configurations)
    - Security policies (WAF, rate limiting)
    - Diagnostic settings
    
    Naming convention: jc-frontdoor-profile
    
    Profile serves all environments (dev, uat) with different routes.
  EOT
  type        = string
}

variable "frontdoor_endpoint_name" {
  description = <<-EOT
    Name of the Front Door endpoint.
    
    The endpoint creates a globally unique hostname:
    {endpoint-name}-{random-hash}.z01.azurefd.net
    
    Example: jc-frontdoor-endpoint-abc123.z01.azurefd.net
    
    This hostname is used:
    - As CNAME target for custom domains
    - For testing before custom domain setup
    - In route configurations
    
    Naming convention: jc-frontdoor-endpoint
  EOT
  type        = string
}

variable "origin_group_name" {
  description = <<-EOT
    Default name prefix for origin groups (not used in hub).
    
    Origin groups are created in spoke modules, not hub.
    This variable is kept for consistency but not utilized.
    
    Each spoke creates its own origin group:
    - dev-origin-group
    - uat-origin-group
  EOT
  type        = string
  default     = "static-assets-origin-group"
}

variable "frontdoor_sku_name" {
  description = <<-EOT
    Front Door SKU tier.
    
    Options:
    1. Standard_AzureFrontDoor:
       - Basic CDN features
       - Public origins only
       - Lower cost
       - Suitable for: Public websites, APIs
    
    2. Premium_AzureFrontDoor:
       - All Standard features
       - Private Link origin support (required for this infrastructure)
       - Advanced security (Managed Rules, Bot Protection)
       - Higher cost
       - Suitable for: Enterprise apps with private origins
    
    This infrastructure requires Premium for:
    - Private Link connections to storage accounts
    - Secure origin communication without public exposure
    - Advanced WAF capabilities
    
    Default: Premium_AzureFrontDoor (required)
  EOT
  type        = string
  default     = "Premium_AzureFrontDoor"
  validation {
    condition = contains([
      "Standard_AzureFrontDoor",
      "Premium_AzureFrontDoor"
    ], var.frontdoor_sku_name)
    error_message = "Front Door SKU must be either Standard_AzureFrontDoor or Premium_AzureFrontDoor."
  }
}

variable "https_redirect_enabled" {
  description = <<-EOT
    Enable automatic HTTP to HTTPS redirection.
    
    When true:
    - All HTTP requests automatically redirect to HTTPS
    - 301 permanent redirect
    - No HTTP traffic reaches origin
    - Improves security posture
    
    When false:
    - HTTP traffic allowed (not recommended)
    - Manual redirect configuration needed
    
    Default: true (always enabled for security)
  EOT
  type        = bool
  default     = true
}

variable "compression_enabled" {
  description = <<-EOT
    Enable compression for eligible content types.
    
    When true:
    - Front Door compresses responses at edge
    - Reduces bandwidth usage
    - Improves page load times
    - Supports gzip and brotli
    
    Compressed content types:
    - text/html, text/css, text/javascript
    - application/json, application/javascript
    - application/xml, image/svg+xml
    
    Not compressed:
    - Already compressed (images, videos)
    - Small files (<1KB)
    - Content with Cache-Control: no-transform
    
    Default: true (recommended for performance)
  EOT
  type        = bool
  default     = true
}

variable "query_string_caching_behavior" {
  description = <<-EOT
    How Front Door handles query strings in caching.
    
    Options:
    1. IgnoreQueryString (default):
       - All query strings cached as same object
       - Example: /page?v=1 and /page?v=2 serve same cache
       - Use for: Static content that doesn't vary by query
    
    2. UseQueryString:
       - Each unique query string cached separately
       - Example: /page?v=1 and /page?v=2 are different caches
       - Use for: Dynamic content varying by query parameters
    
    3. IgnoreSpecifiedQueryStrings:
       - Ignore specific query parameters
       - Useful for: Ignoring tracking parameters (utm_*, fbclid)
    
    4. IncludeSpecifiedQueryStrings:
       - Only specified query parameters affect cache
       - Useful for: Version parameters (v, version)
    
    This infrastructure uses: IgnoreQueryString
    Reason: Static assets don't vary by query string
    
    Default: IgnoreQueryString
  EOT
  type        = string
  default     = "IgnoreQueryString"
  validation {
    condition = contains([
      "IgnoreQueryString",
      "UseQueryString",
      "IgnoreSpecifiedQueryStrings",
      "IncludeSpecifiedQueryStrings"
    ], var.query_string_caching_behavior)
    error_message = "Query string caching behavior must be a valid option."
  }
}

variable "route_patterns" {
  description = <<-EOT
    URL patterns to match for routing (not used in hub).
    
    Routes are created in spoke modules with environment-specific patterns:
    - Dev: ["/dev/*"]
    - UAT: ["/uat/*"]
    
    This variable is kept for consistency but not utilized in hub.
  EOT
  type        = list(string)
  default     = ["/*"]
}

variable "origin_response_timeout_seconds" {
  description = <<-EOT
    Maximum time to wait for origin response.
    
    Range: 16-240 seconds
    Default: 60 seconds
    
    Timeout behavior:
    - If origin doesn't respond within timeout, Front Door returns 504
    - Includes time for origin to start sending response
    - Does not include full response transfer time
    
    Recommendations:
    - Static content: 60 seconds (default)
    - Dynamic APIs: 120 seconds
    - Long-running operations: 240 seconds (maximum)
    
    Considerations:
    - Large files: Timeout is for initial response, not full download
    - Slow origins: Increase timeout to avoid false 504 errors
    - Fast origins: Lower timeout to fail fast
  EOT
  type        = number
  default     = 60
}

variable "forwarding_protocol" {
  description = <<-EOT
    Protocol used when forwarding requests to origin.
    
    Options:
    1. HttpOnly:
       - Always use HTTP to origin
       - Use when: Origin only supports HTTP
       - Security: TLS terminated at Front Door, plain HTTP to origin
    
    2. HttpsOnly (recommended):
       - Always use HTTPS to origin
       - Use when: End-to-end encryption required
       - Security: TLS from client to Front Door, TLS to origin
       - This infrastructure's setting
    
    3. MatchRequest:
       - Use same protocol as client request
       - HTTP request → HTTP to origin
       - HTTPS request → HTTPS to origin
       - Use when: Origin supports both protocols
    
    Default: HttpsOnly
    Reason: Ensures encrypted communication to storage origin
  EOT
  type        = string
  default     = "HttpsOnly"
  validation {
    condition = contains([
      "HttpOnly",
      "HttpsOnly",
      "MatchRequest"
    ], var.forwarding_protocol)
    error_message = "Forwarding protocol must be HttpOnly, HttpsOnly, or MatchRequest."
  }
}

variable "tags" {
  description = <<-EOT
    Tags to apply to Front Door resources.
    
    Common tags:
    - Environment: dev/uat/prod
    - Purpose: cdn/static-assets
    - ManagedBy: terraform
    - CostCenter: Department code
    - Application: Application name
    
    Tags help with:
    - Cost allocation and tracking
    - Resource organization
    - Access control policies
    - Compliance reporting
  EOT
  type        = map(string)
  default = {
    Environment = "dev"
    Purpose     = "cdn"
    ManagedBy   = "terraform"
  }
}