# ==========================================
# Azure Container Registry (ACR) Configuration Variables
# ==========================================
# This module creates a centralized Azure Container Registry that serves as:
# - Central repository for all container images across environments
# - Secure image storage with access control via Azure RBAC
# - Integration point for CI/CD pipelines (build agents push images)
# - Image source for AKS clusters in spoke networks (AcrPull role)
#
# Architecture Role:
# - Deployed in hub resource group for centralized management
# - Shared across dev, uat, and prod environments
# - Build agents (VMSS) push images with AcrPush role
# - AKS clusters pull images with AcrPull role
# - No admin account (security best practice - use managed identities)
#
# Security Features:
# - Public network access enabled (can be restricted to specific IPs)
# - Admin account disabled (RBAC-based access only)
# - Zone redundancy disabled (can enable for Premium SKU)
# - Integration with Azure AD for authentication
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the Azure Container Registry.
    
    Naming constraints:
    - Must be globally unique across all of Azure
    - 5-50 alphanumeric characters only (no hyphens or special chars)
    - Lowercase letters and numbers only
    
    Example: "jcapp2025"
    
    This name becomes part of the registry login server:
    <name>.azurecr.io
  EOT
  type    = string
  default = ""
}

variable "location" {
  description = <<-EOT
    Azure region for the container registry deployment.
    Should match hub resource group location for consistency.
    
    Region selection considerations:
    - Choose region closest to AKS clusters for faster pulls
    - Consider geo-replication for Premium SKU (multi-region)
    - Ensure region supports required SKU tier
  EOT
  type    = string
  default = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group name where ACR will be deployed.
    
    Typically deployed in hub resource group for:
    - Centralized container image management
    - Shared access across multiple spoke environments
    - Simplified RBAC and cost management
    
    Example: "jc-dev-rg" or "jc-prod-rg"
  EOT
  type    = string
  default = ""
}

variable "tags" {
  description = <<-EOT
    Resource tags for ACR instance.
    
    Common tags for tracking and management:
    - Application: "jcapp"
    - Owner: "enfin"
    - Environment: "hub" (shared across environments)
    - ManagedBy: "terraform"
    - CostCenter: for chargeback/showback
    
    Tags are inherited by ACR operations and help with:
    - Cost allocation and reporting
    - Resource organization and filtering
    - Compliance and governance
  EOT
  type        = map(string)
  default     = {}
}

variable "sku" {
  description = <<-EOT
    SKU tier for Azure Container Registry.
    
    Available SKUs:
    - Basic: Low throughput, 10 GB storage, no geo-replication
    - Standard: Medium throughput, 100 GB storage, webhooks
    - Premium: High throughput, 500 GB storage, geo-replication, zone redundancy
    
    SKU comparison:
    - Basic: Dev/test environments, low usage
    - Standard: Production workloads, moderate usage (RECOMMENDED)
    - Premium: Mission-critical, high throughput, multi-region
    
    Example: "Standard" for production workloads
    
    Upgrade path: Can upgrade SKU without recreating registry
  EOT
  type    = string
  default = ""
}