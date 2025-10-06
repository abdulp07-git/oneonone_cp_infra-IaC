# Storage Account with private access
resource "azurerm_storage_account" "main" {
  name                      = var.storage_account_name
  resource_group_name       = var.resource_group_name
  location                  = var.location
  account_tier              = var.account_tier
  account_replication_type  = var.account_replication_type
  account_kind              = var.account_kind
  access_tier               = var.access_tier
  min_tls_version           = "TLS1_2"

  # Private access - deny public access
  public_network_access_enabled   = false
  #allow_nested_items_to_be_public = true

  # CORS configuration for Front Door
  blob_properties {
    dynamic "cors_rule" {
      for_each = var.cors_rules
      content {
        allowed_origins    = cors_rule.value.allowed_origins
        allowed_methods    = cors_rule.value.allowed_methods
        allowed_headers    = cors_rule.value.allowed_headers
        exposed_headers    = cors_rule.value.exposed_headers
        max_age_in_seconds = cors_rule.value.max_age_in_seconds
      }
    }

    # Optimize for CDN caching
    delete_retention_policy {
      days = 7
    }

    versioning_enabled = false
  }

  # Network access rules - deny all public access
  network_rules {
    default_action              = "Deny"
    bypass                      = ["AzureServices", "Logging", "Metrics"]
    virtual_network_subnet_ids  = var.allowed_subnet_ids
  }

  tags = var.tags
}


resource "azurerm_private_endpoint" "blob" {
  name                = "${var.name}-blob-pe"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.subnet_id

  private_service_connection {
    name                           = "${var.name}-blob-psc"
    private_connection_resource_id = azurerm_storage_account.main.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name = "blob-dns-zone-group"
    private_dns_zone_ids = var.private_dns_zone_ids
  }

  tags = var.tags
}


