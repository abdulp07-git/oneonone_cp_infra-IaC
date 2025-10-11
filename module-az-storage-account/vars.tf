# ==========================================
# Storage Account Configuration Variables
# ==========================================
# This module creates an Azure Storage Account with:
# - Private endpoint for secure VNet-only access
# - Blob storage for static assets (images, videos, documents)
# - Integration with Azure Front Door via private link
# - CORS configuration for web applications
# - Network access restrictions (public access disabled)
#
# Usage in Hub-Spoke Architecture:
# - Deployed in each spoke environment (dev, uat)
# - Stores static content for web applications
# - Accessed via Azure Front Door with private endpoint
# - No direct public internet access (security requirement)
# - Private DNS zone in hub for name resolution
#
# Integration Points:
# - Azure Front Door origin for CDN distribution
# - AKS pods via service endpoints for upload/download
# - Private endpoint in spoke VNet
# - DNS resolution via hub private DNS zone
# ==========================================


variable "resource_group_name" {
  description = "Spoke resource group name where the storage account will be created"
  type        = string
}

variable "name" {
  description = <<-EOT
    Base name used for resource naming and tagging.
    Example: "dev" or "uat"
    
    Used to construct names for:
    - Private endpoint: <name>-blob-pe
    - Private service connection: <name>-blob-psc
  EOT
  type = string
}

variable "location" {
  description = "Azure region for storage account deployment. Should match spoke resource group location"
  type        = string
}

variable "storage_account_name" {
  description = <<-EOT
    Globally unique name for the storage account.
    
    Requirements:
    - 3-24 characters
    - Lowercase letters and numbers only (no hyphens, underscores)
    - Must be globally unique across all Azure
    
    Example: "jcdevstatcstorage82025"
    
    Note: Use a naming convention that includes environment and purpose
  EOT
  type        = string
}

variable "account_tier" {
  description = <<-EOT
    Storage account performance tier.
    
    Options:
    - Standard: Cost-effective, HDD-backed storage
    - Premium: SSD-backed storage with low latency
    
    Recommended: Standard for static assets (sufficient performance)
  EOT
  type        = string
  default     = "Standard"
}

variable "account_replication_type" {
  description = <<-EOT
    Data replication strategy for durability.
    
    Options:
    - LRS: Locally redundant (3 copies in single datacenter) - lowest cost
    - ZRS: Zone redundant (3 copies across availability zones) - higher availability
    - GRS: Geo-redundant (6 copies across two regions) - disaster recovery
    - GZRS: Geo-zone redundant (combines ZRS + GRS) - highest durability
    
    Recommended: LRS for non-critical static assets, ZRS for production
  EOT
  type        = string
  default     = "LRS"
}

variable "account_kind" {
  description = <<-EOT
    Type of storage account.
    
    Options:
    - StorageV2: General-purpose v2 (recommended for most scenarios)
    - BlobStorage: Blob-only storage (legacy)
    - BlockBlobStorage: Premium block blob storage
    
    Recommended: StorageV2 for flexibility and feature support
  EOT
  type        = string
  default     = "StorageV2"
}

variable "access_tier" {
  description = <<-EOT
    Default access tier for blob storage.
    
    Options:
    - Hot: Frequently accessed data (higher storage cost, lower access cost)
    - Cool: Infrequently accessed data (lower storage cost, higher access cost)
    
    Recommended: Hot for static assets served via CDN (frequent access)
  EOT
  type        = string
  default     = "Hot"
}


variable "cors_rules" {
  description = <<-EOT
    CORS (Cross-Origin Resource Sharing) rules for web applications.
    
    Allows web browsers to access storage blobs from different domains.
    Essential for Azure Front Door and web application integration.
    
    Default configuration:
    - Allows all origins (*)
    - GET, HEAD, OPTIONS methods
    - All headers allowed and exposed
    - 3600 second cache
    
    Customize for production to restrict origins to specific domains.
  EOT
  type = list(object({
    allowed_origins    = list(string)
    allowed_methods    = list(string)
    allowed_headers    = list(string)
    exposed_headers    = list(string)
    max_age_in_seconds = number
  }))
  default = [
    {
      allowed_origins    = ["*"]
      allowed_methods    = ["GET", "HEAD", "OPTIONS"]
      allowed_headers    = ["*"]
      exposed_headers    = ["*"]
      max_age_in_seconds = 3600
    }
  ]
}

variable "subnet_id" {
  description = <<-EOT
    Subnet ID where the private endpoint will be created.
    
    Should be a shared services subnet in the spoke VNet.
    This subnet must have:
    - Private endpoint network policies disabled
    - Sufficient IP addresses for private endpoints
    - Connectivity to resources that need storage access
  EOT
  type        = string
}

variable "private_dns_zone_ids" {
  description = <<-EOT
    List of private DNS zone IDs for blob storage name resolution.
    
    Format: ["/subscriptions/.../privateDnsZones/privatelink.blob.core.windows.net"]
    
    The private DNS zone:
    - Created in hub resource group for centralized management
    - Linked to all spoke and hub VNets
    - Resolves <storage-account>.blob.core.windows.net to private IP
    - Enables seamless private endpoint connectivity
  EOT
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Map of tags for resource organization, cost tracking, and governance"
  type        = map(string)
  default     = {}
}

variable "allowed_subnet_ids" {
  description = <<-EOT
    List of subnet IDs allowed to access the storage account.
    
    Network access control:
    - Default action: Deny (public access disabled)
    - Allowed subnets can access via service endpoints
    - Essential for AKS pods to upload/download files
    
    Example: AKS subnet ID for application file operations
  EOT
  type        = list(string)
  default     = []
}

variable "allowed_ipranges" {
  description = <<-EOT
    List of IP address ranges allowed to access the storage account.
    
    Format: CIDR notation (e.g., "203.0.113.0/24")
    
    Use cases:
    - Emergency access from specific IPs
    - Build agents or CI/CD systems
    - On-premises network ranges via VPN
    
    Note: Generally prefer VNet integration over IP whitelisting
  EOT
  type = list(string)
  default = []
}

