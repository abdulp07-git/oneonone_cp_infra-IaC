# ==========================================
# Azure Front Door Spoke Configuration Variables
# ==========================================
# This module creates Front Door components for each spoke environment:
# - Origin group for load balancing and health monitoring
# - Origin pointing to storage account via private link
# - Route with path-based routing (/<environment>/*)
# - Rule set with caching policies for different file types
# - Custom rules for content type headers and download behavior
#
# Architecture Integration:
# - Front Door profile created in hub (module-az-hub-frontdoor)
# - Each spoke creates its own origin group and origin
# - Origins connect to storage via private link (secure, no public access)
# - Routes use environment-based path prefixes for isolation
#
# Traffic Flow:
# User → Front Door (CDN edge) → Private Link → Storage Account (spoke)
#
# Caching Strategy:
# - Static assets (images, videos): 1 day cache
# - HTML files: 1 hour cache
# - API endpoints: No cache
# - MPD manifests: No cache with Content-Type header override
# - Download parameter: Forces attachment Content-Disposition
# ==========================================

variable "name" {
  description = <<-EOT
    Environment name for this spoke configuration.
    
    Used to construct names and paths:
    - Origin group: <name>-origin-group
    - Origin: Based on origin_name variable
    - Route: <name>-static-assets-route
    - Rule set: <name>CacheRules
    - Path pattern: /<name>/*
    
    Examples:
    - "dev": Creates dev-origin-group, routes /dev/* paths
    - "uat": Creates uat-origin-group, routes /uat/* paths
    
    Also used for origin priority in multi-environment setups
  EOT
  type = string
}

variable "origin_name" {
  description = <<-EOT
    Name for the Front Door origin.
    
    Identifies the specific storage account origin.
    Should be descriptive and include environment.
    
    Example: "jc-dev-storage-origin"
    
    The origin represents the backend storage account that
    Front Door will fetch content from via private link.
  EOT
  type = string
}

variable "patterns_to_match" {
  description = <<-EOT
    List of URL path patterns this route should match.
    
    Format: ["/<pattern>/*"]
    
    Path-based routing enables:
    - Environment isolation (dev vs uat traffic separation)
    - Multi-origin support from single Front Door
    - Granular caching policies per environment
    
    Examples:
    - ["/dev/*"]: Matches all requests starting with /dev/
    - ["/uat/*"]: Matches all requests starting with /uat/
    - ["/*"]: Matches all requests (catch-all)
    
    Users access: https://<frontdoor>.azurefd.net/dev/assets/image.jpg
    Routes to: dev environment storage account
  EOT
  type = list(string)
}


variable "origin_hostname" {
  description = <<-EOT
    Storage account name (without domain suffix).
    
    Example: "jcdevstatcstorage82025"
    
    Module constructs full hostname:
    - Host name: <origin_hostname>.blob.core.windows.net
    - Origin host header: <origin_hostname>.blob.core.windows.net
    
    Private link connects to:
    <origin_hostname>.blob.core.windows.net → Private IP
    
    Note: Do not include .blob.core.windows.net in this variable
  EOT
  type = string
}

variable "location" {
  description = "Azure region where storage account is located. Used for private link configuration"
  type = string
}

variable "private_link_target_id" {
  description = <<-EOT
    Resource ID of the storage account for private link connection.
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Storage/storageAccounts/{name}
    
    Private Link Benefits:
    - Front Door connects to storage via Azure backbone
    - No public internet traversal
    - Storage account has public access disabled
    - Traffic encrypted end-to-end
    - Optimal routing and performance
    
    Retrieved from module-az-storage-account output: storage_account_id
  EOT
  type = string
}

variable "frontdoor_profile_id" {
  description = <<-EOT
    Resource ID of the Front Door profile (created in hub).
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Cdn/profiles/{name}
    
    The profile contains:
    - Global Front Door configuration
    - Endpoint definitions
    - Multiple origin groups (one per spoke)
    
    Retrieved from module-az-hub-frontdoor output: frontdoor_profile_id
  EOT
  type = string
}

variable "frontdoor_endpoint_id" {
  description = <<-EOT
    Resource ID of the Front Door endpoint (created in hub).
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Cdn/profiles/{profile}/afdEndpoints/{endpoint}
    
    The endpoint provides:
    - Public FQDN for user access
    - HTTPS with Microsoft-managed certificate
    - Multiple routes (one per spoke environment)
    
    Retrieved from module-az-hub-frontdoor output: frontdoor_endpoint_id
  EOT
  type = string
}

variable "frontdoor_sku_name" {
  description = <<-EOT
    Front Door SKU tier (must match profile SKU).
    
    Options:
    - Standard_AzureFrontDoor: Basic CDN features
    - Premium_AzureFrontDoor: Includes private link, WAF, advanced routing
    
    Premium Features:
    - Private link to origins (required for storage private endpoint)
    - Enhanced security rules
    - Advanced caching policies
    - Better performance and SLA
    
    Required: Premium_AzureFrontDoor (for private link support)
  EOT
  type = string
}

variable "https_redirect_enabled" {
  description = <<-EOT
    Enable automatic HTTP to HTTPS redirection.
    
    When enabled:
    - HTTP requests (port 80) automatically redirected to HTTPS (port 443)
    - Ensures all traffic encrypted
    - Better SEO (search engines prefer HTTPS)
    - Prevents mixed content warnings
    
    Recommended: true for all environments
  EOT
  type = string
}

variable "compression_enabled" {
  description = <<-EOT
    Enable automatic content compression.
    
    When enabled, Front Door compresses:
    - Text-based content (HTML, CSS, JS, JSON, XML)
    - Reduces bandwidth usage by 60-80%
    - Faster page load times
    - Lower egress costs
    
    Compression applied when:
    - Content type is compressible
    - Client supports compression (Accept-Encoding: gzip, deflate)
    - File size > 1 KB
    
    Recommended: true for all environments
  EOT
  type = string
}

variable "tags" {
  description = "Map of tags for resource organization, cost tracking, and governance"
  type = map(string)
}

variable "query_string_caching_behavior" {
  description = <<-EOT
    How Front Door handles query strings for caching.
    
    Options:
    - IgnoreQueryString: Cache one version regardless of query params
      * Example: /image.jpg?v=1 and /image.jpg?v=2 serve same cached object
      * Use for: Static assets where query params don't affect content
    
    - UseQueryString: Cache different versions per query string
      * Example: /image.jpg?size=small and /image.jpg?size=large cached separately
      * Use for: Dynamic content based on query parameters
    
    - IgnoreSpecifiedQueryStrings: Ignore specific query params only
      * Example: Ignore utm_source but respect version parameter
    
    - IncludeSpecifiedQueryStrings: Only specified params affect cache
      * Example: Only cache based on size parameter, ignore others
    
    Recommended: IgnoreQueryString for static assets (better cache hit ratio)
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

variable "cdn_frontdoor_origin_path" {
  description = <<-EOT
    Container name in storage account where static assets are stored.
    
    Example: "jc-dev-static-assets"
    
    Front Door appends this path when fetching from origin:
    - User requests: /dev/images/logo.png
    - Front Door fetches: <storage>.blob.core.windows.net/<container>/images/logo.png
    
    Must match the container name created in storage account.
    Retrieved from module-az-container output: name
  EOT
  type = string
}




