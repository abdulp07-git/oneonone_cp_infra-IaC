# ==========================================
# Azure Front Door Profile (Hub Module)
# ==========================================
# This module creates the core Front Door infrastructure in the hub.
# It establishes the global CDN profile and endpoint that will be
# used by all spoke environments (dev, uat) for content delivery.
#
# Architecture Overview:
# ┌─────────────────────────────────────────────────────────────┐
# │ Hub (this module)                                           │
# │ ┌─────────────────────────────────────────────────────────┐ │
# │ │ Front Door Profile (jc-frontdoor-profile)               │ │
# │ │ ├─ Endpoint (jc-frontdoor-endpoint-abc123.z01.azurefd) │ │
# │ └─────────────────────────────────────────────────────────┘ │
# └─────────────────────────────────────────────────────────────┘
#          │                          │
#          ▼                          ▼
# ┌─────────────────┐        ┌─────────────────┐
# │ Dev Spoke       │        │ UAT Spoke       │
# │ ├─ Origin Group │        │ ├─ Origin Group │
# │ ├─ Origin       │        │ ├─ Origin       │
# │ ├─ Route /dev/* │        │ ├─ Route /uat/* │
# │ └─ Rule Sets    │        │ └─ Rule Sets    │
# └─────────────────┘        └─────────────────┘
#
# Why Hub-Spoke Design:
# 1. Cost Efficiency:
#    - Single Front Door profile serves all environments
#    - No need for separate Front Door per environment
#    - Shared global infrastructure
#
# 2. Centralized Management:
#    - Profile-level settings (SKU, timeout) managed in hub
#    - Consistent configuration across environments
#    - Simplified governance and monitoring
#
# 3. Flexible Routing:
#    - Each spoke configures its own routes
#    - Dev: /dev/* → dev storage account
#    - UAT: /uat/* → uat storage account
#    - Independent spoke deployments
#
# 4. Scalability:
#    - Easy to add new environments (staging, prod)
#    - Just create new spoke with new routes
#    - No hub changes needed
#
# Front Door Request Flow:
# 1. Client requests: https://example.com/dev/image.png
# 2. DNS resolves to Front Door edge location (nearest to client)
# 3. Front Door checks cache at edge
# 4. If cache miss, Front Door checks route: /dev/* → dev origin
# 5. Front Door connects to dev storage via Private Link
# 6. Response cached at edge for subsequent requests
# 7. Client receives response from edge location
#
# Components Created:
# 1. Front Door Profile:
#    - Global CDN configuration container
#    - SKU: Premium (for Private Link support)
#    - Timeout: 60 seconds default
#
# 2. Front Door Endpoint:
#    - Global hostname: {name}-{hash}.z01.azurefd.net
#    - Entry point for all traffic
#    - Used as CNAME target for custom domains
#
# Not Created in Hub (created in spoke):
# - Origin Groups: Backend pool configuration
# - Origins: Storage account connections
# - Routes: URL to origin mappings
# - Rule Sets: Caching and transformation rules
# ==========================================

# ==========================================
# Front Door Profile
# ==========================================
# The profile is the top-level Front Door resource
# Contains all configuration for global content delivery

resource "azurerm_cdn_frontdoor_profile" "main" {
  name                = var.frontdoor_profile_name
  resource_group_name = var.resource_group_name

  # SKU determines capabilities:
  # - Standard: Public origins only
  # - Premium: Private Link origins, advanced security
  sku_name            = var.frontdoor_sku_name
  
  response_timeout_seconds = var.origin_response_timeout_seconds

  tags = var.tags
}

# ==========================================
# Front Door Endpoint
# ==========================================
# The endpoint provides the entry point hostname
# Format: {endpoint-name}-{random-hash}.z01.azurefd.net
#
# Usage:
# 1. Testing: Use directly before custom domain setup
# 2. Custom Domains: CNAME your domain to this endpoint
# 3. Route Configuration: Spokes reference this endpoint
#
# Properties:
# - Globally unique hostname (hash ensures uniqueness)
# - Anycast routing to nearest edge location
# - Automatic SSL certificate (*.azurefd.net)

resource "azurerm_cdn_frontdoor_endpoint" "main" {
  name                     = var.frontdoor_endpoint_name
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.main.id
  enabled                  = true

  tags = var.tags
}

