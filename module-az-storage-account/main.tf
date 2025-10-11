# ==========================================
# Storage Account with Private Access Module
# ==========================================
# This module creates an Azure Storage Account configured for secure,
# private-only access with integration to Azure Front Door CDN.
#
# Key Features:
# - Public network access completely disabled
# - Private endpoint for VNet-only access
# - Azure Front Door integration via private link
# - Service endpoints for AKS pod access
# - Private DNS integration for seamless name resolution
# - CORS configuration for web application support
#
# Security Model:
# - No direct public internet access
# - All access via private endpoint or service endpoints
# - Network rules enforce allowed subnets only
# - Azure services bypass (Logging, Metrics) allowed
#
# Usage in Spoke Architecture:
# - Stores static assets (images, videos, documents, CSS, JS)
# - Serves content via Azure Front Door with caching
# - AKS applications upload/download files via service endpoints
# - Management access via Bastion VM through private endpoint
#
# Access Patterns:
# 1. Public Users → Azure Front Door → Private Link → Storage
# 2. AKS Pods → Service Endpoint → Storage (upload/download)
# 3. Bastion VM → Private Endpoint → Storage (management)
# ==========================================

# ==========================================
# Storage Account Resource
# ==========================================
resource "azurerm_storage_account" "main" {
  name                      = var.storage_account_name
  resource_group_name       = var.resource_group_name
  location                  = var.location
  account_tier              = var.account_tier
  account_replication_type  = var.account_replication_type
  account_kind              = var.account_kind
  access_tier               = var.access_tier
  min_tls_version           = "TLS1_2"

  # ==========================================
  # Network Access Configuration
  # ==========================================
  # Critical security settings:
  # - Public access DISABLED (private endpoint only)
  # - No anonymous blob access allowed
  # - All access controlled by network rules
  public_network_access_enabled   = false
  #allow_nested_items_to_be_public = true

  # ==========================================
  # Blob Storage Configuration
  # ==========================================
  blob_properties {

  # CORS Configuration for Web Applications
  # Allows Azure Front Door and web browsers to access blobs
  # across different origins (domains)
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

  # ==========================================
  # Delete Retention Policy
  # ==========================================
  # Soft delete for accidental deletion protection
  # Deleted blobs retained for 7 days before permanent deletion
  # Provides recovery window for mistakes or malicious deletions
    delete_retention_policy {
      days = 7
    }
   # Versioning disabled to reduce storage costs
   # Enable if version history is required for compliance
    versioning_enabled = false
  }

# ==========================================
  # Network Access Rules
  # ==========================================
  # Implements defense-in-depth security model:
  # 1. Default: Deny all access
  # 2. Explicitly allow: Azure services for monitoring/logging
  # 3. Explicitly allow: Specified VNet subnets via service endpoints
  #
  # This ensures storage is never directly accessible from internet
  network_rules {
    default_action              = "Deny"
  # Allow Azure platform services for operational requirements
  # - AzureServices: Internal Azure management operations
  # - Logging: Diagnostic logs to Log Analytics
  # - Metrics: Performance metrics to Azure Monitor
    bypass                      = ["AzureServices", "Logging", "Metrics"]
  # ==========================================
  # VNet Integration via Service Endpoints
  # ==========================================
  # Allows specific subnets to access storage directly
  # Used by AKS pods for file upload/download operations
  #
  # Service endpoints provide:
  # - Direct connectivity from VNet to Azure service
  # - Traffic stays on Azure backbone (no internet)
  # - Optimal routing and performance
  # - Source IP preserved for audit logs
    virtual_network_subnet_ids  = var.allowed_subnet_ids
    
  }

  tags = var.tags
}


# ==========================================
# Private Endpoint for Blob Storage
# ==========================================
# Creates a private endpoint that:
# - Assigns a private IP from spoke VNet
# - Routes all blob traffic through private network
# - Integrates with Azure Front Door via Private Link
# - Enables VNet-based access without public exposure
#
# Private Endpoint Benefits:
# - No public internet exposure of storage
# - Traffic never leaves Azure backbone
# - Seamless integration with Front Door Premium
# - Standard network security controls (NSG, firewall) apply
# - Audit and monitor all access via VNet flow logs

resource "azurerm_private_endpoint" "blob" {
  name                = "${var.name}-blob-pe"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.subnet_id

# ==========================================
# Private Service Connection
# ==========================================
# Establishes the connection between private endpoint and storage
# - Subresource: "blob" (connects to blob service endpoint)
# - Automatic approval (same subscription, no manual approval needed)

  private_service_connection {
    name                           = "${var.name}-blob-psc"
    private_connection_resource_id = azurerm_storage_account.main.id
    subresource_names              = ["blob"]
    is_manual_connection           = false
  }

 # ==========================================
  # Private DNS Zone Integration
  # ==========================================
  # Automatically creates DNS A record in private DNS zone:
  # - <storage-account>.blob.core.windows.net → private IP
  # - <storage-account>.privatelink.blob.core.windows.net → private IP
  #
  # DNS Resolution Flow:
  # 1. Application queries: storageaccount.blob.core.windows.net
  # 2. Private DNS zone responds with private IP (e.g., 10.56.48.5)
  # 3. Traffic routes through VNet to private endpoint
  # 4. No internet egress, no public IP involved
  #
  # The private DNS zone is created in hub for centralized management
  # and linked to all spoke VNets for consistent name resolution
  private_dns_zone_group {
    name = "blob-dns-zone-group"
    private_dns_zone_ids = var.private_dns_zone_ids
  }

  tags = var.tags
}


