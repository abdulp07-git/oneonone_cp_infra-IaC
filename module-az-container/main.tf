# ==========================================
# Azure Storage Container Resource
# ==========================================
# This module creates a blob container within an Azure Storage Account.
# Containers organize blobs (files) and define access policies.
#
# Architecture Context:
# In this infrastructure, containers store static web assets that are
# served via Azure Front Door CDN to end users.
#
# Content Flow:
# Developer uploads → Blob in Container → 
# Front Door (CDN) → Edge Cache → End User
#
# Storage Hierarchy:
# Azure Subscription
#   └── Resource Group (jc-dev-spoke-rg)
#       └── Storage Account (jcdevstatcstorage82025)
#           └── Container (jc-dev-static-assets) ← This resource
#               ├── images/
#               │   ├── logo.png
#               │   └── banner.jpg
#               ├── videos/
#               │   └── intro.mp4
#               └── documents/
#                   └── guide.pdf
#
# Access Architecture:
# This container uses "blob" access level, but actual access is
# controlled by storage account network rules:
#
# Public Internet (blocked at storage account level)
#   ↓
# Azure Front Door Private Link (allowed)
#   ↓
# Storage Account Private Endpoint
#   ↓
# Container (blob access level)
#   ↓
# Blobs
#
# Security Layers:
# 1. Storage Account: public_network_access_enabled = false
# 2. Private Endpoint: Only accessible from VNet/Front Door
# 3. Network Rules: Allowed subnet IDs (AKS subnet)
# 4. Container Access: "blob" level (anonymous read for blobs)
# 5. CORS Rules: Control browser cross-origin access
#
# Why "blob" Access Level?
# - Enables anonymous read access to individual blobs
# - Front Door doesn't need SAS tokens to fetch content
# - Simplifies CDN configuration
# - Listing container requires authentication (secure)
# - Public network access blocked anyway (defense in depth)
#
# Container Access Levels Explained:
#
# 1. Private (default, most secure):
#    - No anonymous access
#    - Requires authentication for all operations
#    - Use with SAS tokens or account keys
#    - Best for: Sensitive data, private files
#
# 2. Blob (this setting):
#    - Anonymous read access to blobs
#    - Cannot list container contents anonymously
#    - Must know blob name to access
#    - Best for: CDN content, public assets
#
# 3. Container (least secure):
#    - Anonymous read access to blobs
#    - Can list all container contents
#    - Full public access
#    - Best for: Completely public data repositories
#
# Use Cases for This Container:
#
# 1. Static Website Assets:
#    - HTML, CSS, JavaScript files
#    - Images, fonts, icons
#    - Client-side resources
#    - SPA application builds
#
# 2. Media Storage:
#    - Images for web pages
#    - Videos for streaming
#    - Audio files
#    - Transcoded media outputs
#
# 3. Document Storage:
#    - PDFs for download
#    - User manuals
#    - Marketing materials
#    - Public documents
#
# 4. Application Assets:
#    - Mobile app resources
#    - Configuration files
#    - Public data files
#    - Cached content
#
# Front Door Integration:
# This container is configured as a Front Door origin:
# - Origin path: /<container-name>
# - Private Link connection from Front Door
# - CDN caching rules applied
# - Geographic distribution via edge locations
#
# Content Upload Methods:
#
# 1. Azure Portal:
#    Storage Account → Containers → Upload
#
# 2. Azure CLI:
#    az storage blob upload \
#      --account-name <account> \
#      --container-name <container> \
#      --name <blob-name> \
#      --file <local-file>
#
# 3. Azure Storage Explorer (GUI):
#    Connect → Browse → Upload
#
# 4. AzCopy (bulk transfers):
#    azcopy copy <local-path> \
#      https://<account>.blob.core.windows.net/<container>
#
# 5. CI/CD Pipeline:
#    - Build static assets
#    - Upload to container automatically
#    - Front Door serves updated content
#
# Performance Considerations:
# - Blob storage optimized for large objects
# - Hot access tier for frequently accessed content
# - CDN caching reduces storage account load
# - Private Link provides low-latency access from Azure
# ==========================================

resource "azurerm_storage_container" "main" {
  # ==========================================
  # Container Identification
  # ==========================================
  name = var.name
  
  # ==========================================
  # Parent Storage Account Reference
  # ==========================================
  # Links container to its parent storage account
  # Container inherits account's network and security settings
  storage_account_id = var.storage-account-id
  
  # ==========================================
  # Container Access Level
  # ==========================================
  # "blob" = Anonymous read access to individual blobs
  # 
  # Why "blob" level is safe here:
  # - Storage account blocks public network access
  # - Access only via private endpoint
  # - Front Door uses Private Link connection
  # - Effectively secured despite "blob" setting
  #
  # Alternative access levels:
  # - "private": Most secure, requires auth (would need SAS tokens)
  # - "container": Least secure, allows listing (not recommended)
  #
  # With "blob" access:
  # Can access: https://account.blob.core.windows.net/container/file.jpg
  # Cannot list: https://account.blob.core.windows.net/container?restype=container&comp=list
  container_access_type = "blob"
}