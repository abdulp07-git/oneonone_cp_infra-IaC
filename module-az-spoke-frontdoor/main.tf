resource "azurerm_cdn_frontdoor_origin_group" "main" {
  name                     = "${var.name}-origin-group"
  cdn_frontdoor_profile_id = var.frontdoor_profile_id
  session_affinity_enabled = false

  restore_traffic_time_to_healed_or_new_endpoint_in_minutes = 10


  load_balancing {
    additional_latency_in_milliseconds = 50
    sample_size                        = 4
    successful_samples_required        = 3
  }
}

# Origin pointing to Storage Account via Private Link
resource "azurerm_cdn_frontdoor_origin" "main" {
  name                          = var.origin_name
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.main.id
  enabled                       = true

  certificate_name_check_enabled = true
  # host_name                      = "${var.origin_hostname}.privatelink.blob.core.windows.net"
  host_name                      = "${var.origin_hostname}.blob.core.windows.net"
  origin_host_header             = "${var.origin_hostname}.blob.core.windows.net"
  priority                       = var.name == "dev" ? 1 : var.name == "uat" ? 2 : 3
  weight                         = 1000

  private_link {
    location               = var.location
    private_link_target_id = var.private_link_target_id
    request_message        = "Request access for Front Door"
    target_type            = "blob"
  }

  lifecycle {
    ignore_changes = [
      private_link[0].private_link_target_id
    ]
  }
}



# # Rule Set for Cache Control
resource "azurerm_cdn_frontdoor_rule_set" "cache_rules" {
  name                     = "${var.name}CacheRules"
  cdn_frontdoor_profile_id = var.frontdoor_profile_id
}

# Static asset cache - Rule 1 (Images and Icons)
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

# Static asset cache - Rule 2 (Video, Audio, and Web Assets)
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

# Static asset cache - Rule 3 (Documents and Scripts)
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

# HTML cache rules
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


# Rule for API Endpoints - No Cache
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

# MPD file cache rule with Content-Type header override
# MPD file rule with Content-Type header override (no caching)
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



# Route for Static Assets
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