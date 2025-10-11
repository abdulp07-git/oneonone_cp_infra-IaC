# ==========================================
# Azure Front Door Spoke Module
# ==========================================
# This module creates Front Door components for serving static assets
# from a spoke environment's storage account via CDN with caching.
#
# Architecture Components:
# 1. Origin Group: Load balancing and health monitoring
# 2. Origin: Storage account connection via private link
# 3. Rule Set: Caching policies for different content types
# 4. Route: Path-based routing and caching configuration
#
# Content Delivery Flow:
# User Request → Front Door Edge (cached?) → 
# Yes: Serve from edge cache →
# No: Private Link → Storage Account → Cache at edge → Serve to user
#
# Caching Strategy by Content Type:
# - Images/Icons (jpg, png, svg, etc.): 1 day cache
# - Videos/Audio (mp4, webm, etc.): 1 day cache
# - Documents/Scripts (js, pdf, csv): 1 day cache
# - HTML files: 1 hour cache (more frequent updates)
# - API endpoints (/api/*): No cache (dynamic content)
# - MPD manifests: No cache + Content-Type header override
# - Download parameter: Adds Content-Disposition: attachment header
#
# Multi-Environment Support:
# - Each spoke (dev, uat) has separate origin group
# - Path-based routing: /dev/* → dev origin, /uat/* → uat origin
# - Origin priority determines failover order across environments
#
# Security & Performance:
# - Private link ensures storage never exposed publicly
# - HTTPS enforcement with automatic redirect
# - Compression reduces bandwidth by 60-80%
# - Edge caching reduces origin load and latency
# ==========================================

# ==========================================
# Origin Group Configuration
# ==========================================
# Manages health monitoring and load balancing for origins
#
# Health Monitoring:
# - Automatically removes unhealthy origins from rotation
# - Restores traffic after healing (10 minutes)
# - Ensures high availability
#
# Load Balancing:
# - Distributes traffic across healthy origins
# - Latency-based routing (50ms tolerance)
# - Sample size: 4 requests for health determination
# - Success threshold: 3/4 samples must succeed

resource "azurerm_cdn_frontdoor_origin_group" "main" {
  name                     = "${var.name}-origin-group"
  cdn_frontdoor_profile_id = var.frontdoor_profile_id
  session_affinity_enabled = false

  restore_traffic_time_to_healed_or_new_endpoint_in_minutes = 10

  # ==========================================
  # Load Balancing Configuration
  # ==========================================
  # Determines how traffic is distributed
  load_balancing {
    additional_latency_in_milliseconds = 50
    sample_size                        = 4
    successful_samples_required        = 3
  }
}

# ==========================================
# Origin Configuration (Storage Account)
# ==========================================
# Connects Front Door to storage account via private link
#
# Private Link Benefits:
# - Traffic never traverses public internet
# - Storage account has public access disabled
# - Optimal routing via Azure backbone
# - Enhanced security and compliance
# - Consistent low latency
resource "azurerm_cdn_frontdoor_origin" "main" {
  name                          = var.origin_name
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.main.id
  enabled                       = true

# SSL certificate validation (ensures trusted connection)
  certificate_name_check_enabled = true

   # ==========================================
  # Origin Hostname Configuration
  # ==========================================
  # Points to storage account blob endpoint
  # - host_name: Used for private link connection
  # - origin_host_header: Sent in Host header to origin
  #
  # Note: Public endpoint used here, but access via private link
  # Private endpoint DNS resolution handled automatically

  # host_name                      = "${var.origin_hostname}.privatelink.blob.core.windows.net"
  host_name                      = "${var.origin_hostname}.blob.core.windows.net"
  origin_host_header             = "${var.origin_hostname}.blob.core.windows.net"

  # ==========================================
  # Origin Priority for Multi-Environment
  # ==========================================
  # Determines failover order when multiple origins exist
  # Lower priority = preferred origin
  #
  # Priority assignment:
  # - dev = 1 (highest priority)
  # - uat = 2
  # - prod = 3 (if exists)
  #
  # Used for active-passive failover scenarios

  priority                       = var.name == "dev" ? 1 : var.name == "uat" ? 2 : 3
  weight                         = 1000

# ==========================================
  # Private Link Configuration
  # ==========================================
  # Establishes private connection to storage account
  #
  # Connection Flow:
  # 1. Front Door creates private endpoint in storage subnet
  # 2. Private endpoint assigned private IP from VNet
  # 3. Traffic routes: Front Door → Private Link → Storage Private IP
  # 4. No public internet traversal
  #
  # Request message shown to storage account owner for approval
  # (auto-approved in same subscription)

  private_link {
    location               = var.location
    private_link_target_id = var.private_link_target_id
    request_message        = "Request access for Front Door"
    target_type            = "blob"
  }

# ==========================================
  # Lifecycle Management
  # ==========================================
  # Prevents recreation when private link target changes
  # Useful during storage account updates or migrations

  lifecycle {
    ignore_changes = [
      private_link[0].private_link_target_id
    ]
  }
}



# ==========================================
# Rule Set for Cache Control
# ==========================================
# Contains all caching rules evaluated before serving content
#
# Rule Evaluation:
# - Rules evaluated in priority order (10, 20, 30, etc.)
# - First matching rule applied
# - Subsequent rules skipped
# - behavior_on_match = "Continue" allows multiple rules to apply
resource "azurerm_cdn_frontdoor_rule_set" "cache_rules" {
  name                     = "${var.name}CacheRules"
  cdn_frontdoor_profile_id = var.frontdoor_profile_id
}

# ==========================================
# Caching Rule 1: Static Images and Icons
# ==========================================
# Cache duration: 1 day
# File types: jpg, jpeg, png, gif, webp, heif, heic, ico, svg, pdf
#
# Rationale:
# - Images rarely change
# - Large file sizes benefit from caching
# - Reduces origin load significantly
# - Improves user experience (faster load)

resource "azurerm_cdn_frontdoor_rule" "static_assets_cache_1" {
  depends_on = [ azurerm_cdn_frontdoor_origin.main, azurerm_cdn_frontdoor_origin_group.main]
  name                      = "${var.name}StaticAssetsCacheRule1"
  cdn_frontdoor_rule_set_id = azurerm_cdn_frontdoor_rule_set.cache_rules.id
  order                     = 10
  behavior_on_match         = "Continue"

  conditions {
    url_file_extension_condition {
      operator         = "Equal"
      negate_condition = false
      match_values     = ["jpg", "jpeg", "png", "gif", "webp", "heif", "heic", "ico", "svg", "pdf"]
      transforms       = ["Lowercase"]
    }
  }

  actions {
    route_configuration_override_action {
      cache_duration                   = "1.00:00:00"  # 1 day for static assets
      cdn_frontdoor_origin_group_id    = azurerm_cdn_frontdoor_origin_group.main.id
      forwarding_protocol              = "HttpsOnly"
      cache_behavior                   = "OverrideAlways"
      query_string_caching_behavior    = var.query_string_caching_behavior
      compression_enabled              = true
    }
  }
}

# ==========================================
# Caching Rule 2: Video, Audio, and CSS
# ==========================================
# Cache duration: 1 day
# File types: mp4, m4v, mov, avi, webm, ts, hevc, m4a, wav, css
#
# Rationale:
# - Video files are very large (high cache value)
# - Audio files benefit from edge delivery
# - CSS rarely changes after deployment
resource "azurerm_cdn_frontdoor_rule" "static_assets_cache_2" {
  depends_on = [ azurerm_cdn_frontdoor_origin.main, azurerm_cdn_frontdoor_origin_group.main]
  name                      = "StaticAssetsCacheRule2"
  cdn_frontdoor_rule_set_id = azurerm_cdn_frontdoor_rule_set.cache_rules.id
  order                     = 20
  behavior_on_match         = "Continue"

  conditions {
    url_file_extension_condition {
      operator         = "Equal"
      negate_condition = false
      match_values     = ["mp4", "m4v", "mov", "avi", "webm", "ts", "hevc", "m4a", "wav", "css"]
      transforms       = ["Lowercase"]
    }
  }

  actions {
    route_configuration_override_action {
      cache_duration                   = "1.00:00:00"  # 1 day for static assets
      cdn_frontdoor_origin_group_id    = azurerm_cdn_frontdoor_origin_group.main.id
      forwarding_protocol              = "HttpsOnly"
      cache_behavior                   = "OverrideAlways"
      query_string_caching_behavior    = var.query_string_caching_behavior
      compression_enabled              = true
    }
  }
}

# ==========================================
# Caching Rule 3: Documents and Scripts
# ==========================================
# Cache duration: 1 day
# File types: js, txt, rtf, doc, docx, xls, xlsx, csv, odt
#
# Rationale:
# - JavaScript files versioned (safe to cache)
# - Documents rarely change
# - Office files benefit from edge caching

resource "azurerm_cdn_frontdoor_rule" "static_assets_cache_3" {
  name                      = "StaticAssetsCacheRule3"
  depends_on = [ azurerm_cdn_frontdoor_origin.main, azurerm_cdn_frontdoor_origin_group.main]
  cdn_frontdoor_rule_set_id = azurerm_cdn_frontdoor_rule_set.cache_rules.id
  order                     = 30
  behavior_on_match         = "Continue"

  conditions {
    url_file_extension_condition {
      operator         = "Equal"
      negate_condition = false
      match_values     = ["js", "txt", "rtf", "doc", "docx", "xls", "xlsx", "csv", "odt"]
      transforms       = ["Lowercase"]
    }
  }

  actions {
    route_configuration_override_action {
      cache_duration                   = "1.00:00:00"  # 1 day for static assets
      cdn_frontdoor_origin_group_id    = azurerm_cdn_frontdoor_origin_group.main.id
      forwarding_protocol              = "HttpsOnly"
      cache_behavior                   = "OverrideAlways"
      query_string_caching_behavior    = var.query_string_caching_behavior
      compression_enabled              = true
    }
  }
}

# ==========================================
# Caching Rule 4: HTML Files
# ==========================================
# Cache duration: 1 hour
# File types: html, htm
#
# Rationale:
# - HTML updated more frequently than assets
# - Shorter cache ensures users see updates sooner
# - Balance between performance and freshness
resource "azurerm_cdn_frontdoor_rule" "html_cache" {
  name                      = "HTMLCacheRule"
  depends_on = [ azurerm_cdn_frontdoor_origin.main, azurerm_cdn_frontdoor_origin_group.main]
  cdn_frontdoor_rule_set_id = azurerm_cdn_frontdoor_rule_set.cache_rules.id
  order                     = 40
  behavior_on_match        = "Continue"

  conditions {
    url_file_extension_condition {
      operator         = "Equal"
      negate_condition = false
      match_values     = ["html", "htm"]
      transforms       = ["Lowercase"]
    }
  }

  actions {
    route_configuration_override_action {
      cache_duration                   = "01:00:00"  # 1 hour for HTML files
      cdn_frontdoor_origin_group_id    = azurerm_cdn_frontdoor_origin_group.main.id
      forwarding_protocol              = "HttpsOnly"
      cache_behavior                   = "OverrideAlways"
      query_string_caching_behavior    = var.query_string_caching_behavior
      compression_enabled              = true
    }
  }
}


# ==========================================
# Caching Rule 5: API Endpoints (No Cache)
# ==========================================
# Cache: Disabled
# Path pattern: /api/*
#
# Rationale:
# - API responses are dynamic
# - Caching would serve stale data
# - Authentication/authorization per request
# - Real-time data requirements
resource "azurerm_cdn_frontdoor_rule" "api_no_cache" {

  name                      = "APINoCacheRule"
  depends_on = [ azurerm_cdn_frontdoor_origin.main, azurerm_cdn_frontdoor_origin_group.main]
  cdn_frontdoor_rule_set_id = azurerm_cdn_frontdoor_rule_set.cache_rules.id
  order                     = 50
  behavior_on_match        = "Continue"

  conditions {
    url_path_condition {
      operator         = "BeginsWith"
      negate_condition = false
      match_values     = ["/api/"]
      transforms       = ["Lowercase"]
    }
  }

  actions {
    route_configuration_override_action {
      cdn_frontdoor_origin_group_id    = azurerm_cdn_frontdoor_origin_group.main.id
      forwarding_protocol              = "HttpsOnly"
      cache_behavior                   = "Disabled"
      compression_enabled              = false
    }
  }
}

# ==========================================
# Caching Rule 6: MPD Manifest Files
# ==========================================
# Cache: Disabled
# Content-Type: application/dash+xml (override)
# File type: mpd (MPEG-DASH manifest)
#
# Rationale:
# - MPD manifests must be fresh for adaptive streaming
# - Content-Type header required for proper player behavior
# - Manifest points to video segments with current availability
resource "azurerm_cdn_frontdoor_rule" "mpd_content_type" {
  name                      = "MPDContentTypeRule"
  depends_on               = [azurerm_cdn_frontdoor_origin.main, azurerm_cdn_frontdoor_origin_group.main]
  cdn_frontdoor_rule_set_id = azurerm_cdn_frontdoor_rule_set.cache_rules.id
  order                    = 60
  behavior_on_match        = "Continue"

  conditions {
    url_file_extension_condition {
      operator         = "Equal"
      negate_condition = false
      match_values     = ["mpd"]
      transforms       = ["Lowercase"]
    }
  }

  actions {
    
    route_configuration_override_action {
      cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.main.id
      forwarding_protocol           = "HttpsOnly"
      cache_behavior                = "Disabled"
    }
    response_header_action {
      header_action = "Overwrite"
      header_name   = "Content-Type"
      value         = "application/dash+xml"
    }
  }
}

# ==========================================
# Caching Rule 7: Force Download via Query Parameter
# ==========================================
# Trigger: ?download=true in URL
# Action: Add Content-Disposition: attachment header
#
# Rationale:
# - Forces browser to download instead of display
# - Useful for PDFs, images, videos that should be saved
# - User-initiated download behavior
#
# Example: /dev/documents/report.pdf?download=true
# Result: Browser prompts save dialog instead of opening inline
resource "azurerm_cdn_frontdoor_rule" "download_content_disposition" {
  name                      = "DownloadContentDispositionRule"
  depends_on                = [azurerm_cdn_frontdoor_origin.main, azurerm_cdn_frontdoor_origin_group.main]
  cdn_frontdoor_rule_set_id = azurerm_cdn_frontdoor_rule_set.cache_rules.id
  order                     = 70
  behavior_on_match         = "Continue"

  conditions {
    query_string_condition {
      operator         = "Contains"
      negate_condition = false
      match_values     = ["download=true"]
      transforms       = ["Lowercase"]
    }
  }

  actions {
    response_header_action {
      header_action = "Overwrite"
      header_name   = "Content-Disposition"
      value         = "attachment"
    }
  }
}



# ==========================================
# Route Configuration
# ==========================================
# Maps URL patterns to origin group and applies caching rules
#
# Route Characteristics:
# - Path-based: /<environment>/* (e.g., /dev/*, /uat/*)
# - HTTPS enforcement with HTTP redirect
# - Compression enabled for text content
# - Custom rule set applied
# - Linked to default Front Door domain
resource "azurerm_cdn_frontdoor_route" "static_assets" {
  name                          = "${var.name}-static-assets-route"
  cdn_frontdoor_endpoint_id     = var.frontdoor_endpoint_id
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.main.id
  cdn_frontdoor_origin_ids      = [azurerm_cdn_frontdoor_origin.main.id]
  enabled                       = true

  forwarding_protocol           = "HttpsOnly"    #HttpsOnly
  https_redirect_enabled        = true #true
  patterns_to_match             = ["/${var.cdn_frontdoor_origin_path}/*"]
  cdn_frontdoor_origin_path     = "/${var.cdn_frontdoor_origin_path}"
  link_to_default_domain        = true
  supported_protocols           = var.https_redirect_enabled ? ["Http", "Https"] : ["Https"]
  cdn_frontdoor_rule_set_ids    = [azurerm_cdn_frontdoor_rule_set.cache_rules.id]
  cache {
    compression_enabled       = var.compression_enabled

    # ==========================================
    # Compressible Content Types
    # ==========================================
    # Front Door compresses these MIME types automatically
    # Reduces bandwidth usage by 60-80% for text content

    content_types_to_compress = [
      "application/eot",
      "application/font",
      "application/font-sfnt",
      "application/javascript",
      "application/json",
      "application/opentype",
      "application/otf",
      "application/pkcs7-mime",
      "application/truetype",
      "application/ttf",
      "application/vnd.ms-fontobject",
      "application/xhtml+xml",
      "application/xml",
      "application/xml+rss",
      "application/x-font-opentype",
      "application/x-font-truetype",
      "application/x-font-ttf",
      "application/x-httpd-cgi",
      "application/x-javascript",
      "application/x-mpegurl",
      "application/x-opentype",
      "application/x-otf",
      "application/x-perl",
      "application/x-ttf",
      "font/eot",
      "font/ttf",
      "font/otf",
      "font/opentype",
      "image/svg+xml",
      "text/css",
      "text/csv",
      "text/html",
      "text/javascript",
      "text/js",
      "text/plain",
      "text/richtext",
      "text/tab-separated-values",
      "text/xml",
      "text/x-script",
      "text/x-component",
      "text/x-java-source"
    ]

    query_string_caching_behavior = var.query_string_caching_behavior
  }

depends_on = [ azurerm_cdn_frontdoor_origin_group.main,
azurerm_cdn_frontdoor_origin.main ]
  # Ensure proper creation order
}


# Add data source to get private endpoint connection details