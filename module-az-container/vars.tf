# ==========================================
# Azure Storage Container Configuration Variables
# ==========================================
# This module creates a blob container within an Azure Storage Account.
# Containers are used to organize blobs (files) similar to directories in a file system.
#
# Architecture Role:
# Storage Account → Container → Blobs (files)
#
# In this infrastructure, containers are used for:
# - Static web assets (HTML, CSS, JS, images, videos)
# - CDN content delivery via Azure Front Door
# - Application file storage
# - Media transcoding output storage
#
# Container vs Storage Account:
# - Storage Account: Top-level resource with endpoint and access keys
# - Container: Logical grouping within storage account
# - Blobs: Individual files stored in containers
#
# Access Flow in This Infrastructure:
# Client → Azure Front Door → Private Endpoint → 
# Storage Account → Container → Blob
#
# Container Access Levels:
# This module uses "blob" access level, which means:
# - Anonymous read access to blobs
# - List container contents requires authentication
# - Public CDN access without SAS tokens
#
# Available access levels:
# - private: No anonymous access (default for security)
# - blob: Anonymous read for blobs, no listing
# - container: Anonymous read and list (least secure)
#
# Security Note:
# While access is "blob" level, the storage account has:
# - public_network_access_enabled = false
# - Access only via private endpoint
# - Front Door uses Private Link for access
# - Effectively secured despite "blob" access level
#
# Use Cases:
# - Static website hosting (SPA applications)
# - Media storage (images, videos for streaming)
# - Backup and archive storage
# - Application data storage
# - CDN origin for content delivery
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the blob container.
    
    Container naming rules (Azure requirements):
    - 3-63 characters in length
    - Lowercase letters, numbers, and hyphens only
    - Must start and end with letter or number
    - No consecutive hyphens
    - Cannot use reserved names (like "vhds")
    
    Naming convention: <company>-<env>-<purpose>
    Example: "jc-dev-static-assets"
    
    Container names:
    - Must be unique within the storage account
    - Become part of the blob URL
    - Used in Front Door origin configuration
    
    URL structure:
    https://<storage-account>.blob.core.windows.net/<container>/<blob>
    
    Example:
    https://jcdevstatcstorage82025.blob.core.windows.net/jc-dev-static-assets/images/logo.png
    
    In this infrastructure:
    - Format: "jc-<env>-static-assets"
    - Purpose: Store static web content
    - Accessed via Front Door CDN
    - Not accessed directly by end users
    
    Container organization strategies:
    1. Single container (this approach):
       All content in one container with folder structure
       Pros: Simple, single origin for CDN
       Cons: All content has same access level
    
    2. Multiple containers:
       Separate containers for public/private content
       Pros: Granular access control, isolated security
       Cons: More complex CDN configuration
    
    Best practices:
    - Use descriptive names indicating content type
    - Include environment in name for clarity
    - Keep names short but meaningful
    - Avoid generic names like "data" or "files"
  EOT
  type = string
}

variable "storage-account-id" {
  description = <<-EOT
    Resource ID of the parent Azure Storage Account.
    
    The container is created within this storage account.
    Must be a valid, existing storage account resource ID.
    
    Taken from storage account module output:
    module.storage_account.storage_account_id
    
    Format:
    /subscriptions/{subscription-id}/resourceGroups/{rg}/providers/Microsoft.Storage/storageAccounts/{account-name}
    
    Example:
    /subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-dev-spoke-rg/providers/Microsoft.Storage/storageAccounts/jcdevstatcstorage82025
    
    Container inherits from storage account:
    - Network access rules (private endpoint, firewall)
    - Encryption settings (keys, algorithms)
    - Replication type (LRS, GRS, ZRS)
    - Performance tier (Standard, Premium)
    - Account type (StorageV2, BlobStorage)
    - Access tier (Hot, Cool, Archive)
    
    Container-specific settings:
    - Access level (private, blob, container)
    - Metadata and tags
    - Default encryption scope
    - Immutability policies
    
    Dependency:
    This module has implicit dependency on storage account.
    Terraform ensures storage account exists before creating container.
    
    Multiple containers:
    Single storage account can have many containers:
    - Dev account: static-assets, uploads, backups
    - Each container serves different purpose
    - Shared authentication and networking
    - Individual access control per container
  EOT
  type = string
}