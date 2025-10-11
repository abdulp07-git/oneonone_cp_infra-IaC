# ==========================================
# User-Assigned Managed Identity Variables
# ==========================================
# This module creates an Azure user-assigned managed identity
# for use with Azure services that need to authenticate to other
# Azure resources without using credentials.
#
# Managed Identity Overview:
# Azure managed identities eliminate the need for credentials in code
# by providing Azure services with an automatically managed identity
# in Azure Active Directory.
#
# Two Types of Managed Identities:
#
# 1. System-Assigned Managed Identity:
#    - Lifecycle tied to the resource
#    - Created when you enable identity on resource
#    - Deleted when resource is deleted
#    - Cannot be shared across resources
#    - Example: AKS cluster identity, VM identity
#    - Use when: Identity needed for single resource only
#
# 2. User-Assigned Managed Identity (THIS MODULE):
#    - Standalone Azure resource
#    - Created independently of resources using it
#    - Can be shared across multiple resources
#    - Persists when resources are deleted
#    - Example: APIM identity, App Gateway identity
#    - Use when: Multiple resources need same identity
#
# Benefits of Managed Identities:
# ✓ No credentials to manage (no passwords, keys, secrets)
# ✓ Azure automatically rotates credentials
# ✓ Cannot be compromised through code leaks
# ✓ Simplified RBAC (assign roles to identity)
# ✓ Audit trail through Azure AD
# ✓ Works with Key Vault, Storage, ACR, etc.
#
# Common Use Cases in This Infrastructure:
#
# 1. API Management (APIM):
#    - Access Key Vault for SSL certificates
#    - Read secrets for backend authentication
#    - Identity shared across APIM instances
#
# 2. Application Gateway:
#    - Access Key Vault for SSL certificates
#    - Read certificate secrets
#    - Identity used for certificate management
#
# 3. Shared Services:
#    - Multiple resources need same access
#    - Centralized identity management
#    - Consistent permissions across resources
#
# Why User-Assigned vs System-Assigned:
#
# Choose User-Assigned When:
# ✓ Multiple resources need same identity
# ✓ Identity should persist if resource deleted
# ✓ Want to pre-create identity and permissions
# ✓ Identity lifecycle independent of resource
# ✓ Need to assign permissions before resource creation
#
# Choose System-Assigned When:
# ✓ Identity needed for single resource only
# ✓ Want automatic cleanup when resource deleted
# ✓ Simpler management (no separate resource)
# ✓ Identity lifecycle tied to resource
#
# How It Works:
# ┌─────────────────────────────────────────────────────────┐
# │ Step 1: Create User-Assigned Identity (this module)    │
# │ - Creates identity in Azure AD                         │
# │ - Generates Principal ID (Object ID)                   │
# │ - Identity exists independently                        │
# └─────────────────────────────────────────────────────────┘
#                          ▼
# ┌─────────────────────────────────────────────────────────┐
# │ Step 2: Assign RBAC Roles                              │
# │ - Grant permissions to Principal ID                    │
# │ - Example: Key Vault Secrets User on Key Vault        │
# │ - Example: AcrPull on Container Registry               │
# └─────────────────────────────────────────────────────────┘
#                          ▼
# ┌─────────────────────────────────────────────────────────┐
# │ Step 3: Attach Identity to Resource                    │
# │ - APIM configured to use this identity                 │
# │ - App Gateway configured to use this identity          │
# │ - Resource can now authenticate as this identity       │
# └─────────────────────────────────────────────────────────┘
#                          ▼
# ┌─────────────────────────────────────────────────────────┐
# │ Step 4: Resource Uses Identity                         │
# │ - APIM accesses Key Vault using identity              │
# │ - Azure AD issues token to identity                   │
# │ - Key Vault validates token and grants access         │
# │ - No credentials needed in APIM configuration          │
# └─────────────────────────────────────────────────────────┘
#
# Authentication Flow:
# 1. Resource (APIM) requests access to Key Vault
# 2. Azure AD authenticates resource using managed identity
# 3. Azure AD issues access token to identity
# 4. Resource presents token to Key Vault
# 5. Key Vault validates token against RBAC assignments
# 6. Key Vault grants access if authorized
# 7. All automatic - no credentials in code
# ==========================================

variable "name" {
  description = <<-EOT
    Name prefix for the user-assigned managed identity.
    
    The actual identity resource name will be: {name}-identity
    
    Naming Convention:
    - Use purpose-based naming: "apim", "appgwy", "shared-services"
    - Keep short but descriptive
    - Avoid generic names like "identity" or "managed-id"
    
    Examples:
    - name = "apim" creates "apim-identity"
    - name = "appgwy" creates "appgwy-identity"
    - name = "backup-service" creates "backup-service-identity"
    
    Current Usage in Infrastructure:
    
    APIM Identity:
    ```hcl
    module "apim_identity" {
      source         = "../module-az-useridentity"
      name           = "apim"
      location       = var.location
      resourcegroup  = module.hub_rg.name
    }
    # Creates: apim-identity
    # Used by: API Management service
    # Purpose: Access Key Vault for SSL certificates
    ```
    
    App Gateway Identity:
    ```hcl
    module "appgwy_identity" {
      source         = "../module-az-useridentity"
      name           = "appgwy"
      location       = var.location
      resourcegroup  = module.hub_rg.name
    }
    # Creates: appgwy-identity
    # Used by: Application Gateway
    # Purpose: Access Key Vault for SSL certificates
    ```
    
    Identity Naming Best Practices:
    ✓ Reflect purpose in name (apim, appgwy, monitoring)
    ✓ Include environment if identity is environment-specific
    ✓ Keep consistent with resource naming patterns
    ✓ Document which resources use the identity
    
    Identity Visibility:
    - Appears in Azure Portal: Managed Identities
    - Shows as principal in RBAC assignments
    - Listed in Azure AD (but not regular user)
    - Searchable by name in Azure
    
    Identity Scope:
    - Identity is scoped to subscription
    - Can be used by resources in same subscription
    - Can be granted access to resources in other subscriptions
    - Cross-subscription access requires RBAC in target subscription
  EOT
  type        = string
}

variable "location" {
  description = <<-EOT
    Azure region where the identity resource will be created.
    
    Important: Identity is a regional resource
    - Must be in same region as resources using it
    - Cannot move identity to different region
    - Must recreate identity if region change needed
    
    Best Practice: Use same region as the resources
    - APIM identity: same region as APIM service
    - App Gateway identity: same region as App Gateway
    - Reduces authentication latency
    - Consistent with other resources
    
    Examples:
    - "centralindia" for resources in Central India
    - "eastus" for resources in East US
    - "westeurope" for resources in West Europe
    
    Region Considerations:
    
    Single Region Deployment:
    ```hcl
    # All resources in same region
    location = "centralindia"
    
    # Identity, APIM, App Gateway all in centralindia
    # Optimal performance
    # Simplified management
    ```
    
    Multi-Region Deployment:
    ```hcl
    # Identity in primary region
    location = var.primary_region  # centralindia
    
    # Resources in same region can use this identity
    # Resources in other regions need separate identity
    # Or identity can span regions (with some latency)
    ```
    
    Cross-Region Usage:
    - Identity can authenticate from any region
    - Slight additional latency for cross-region auth
    - Usually not significant for most workloads
    - Consider if latency-sensitive authentication
    
    Disaster Recovery:
    - Identity itself is highly available in region
    - For DR, may need identity in secondary region
    - Alternative: Identity in primary can work in DR region
    - Plan identity strategy as part of DR planning
    
    Cost:
    - Identity resource itself: No cost
    - Only pay for resources using the identity
    - No additional charge for cross-region usage
    - No data transfer charges for identity authentication
  EOT
  type        = string
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group where the managed identity will be created.
    
    Best Practice: Use the resource group of the resources using the identity
    - APIM identity: Hub resource group (where APIM lives)
    - App Gateway identity: Hub resource group (where App Gateway lives)
    - Keeps related resources organized together
    
    Resource Group Strategy:
    
    Option 1: Identity in Same RG as Resource (Recommended)
    ```hcl
    # APIM and its identity in hub RG
    module "hub_rg" {
      source   = "../module-az-resource-group"
      name     = "jc-default-hub-rg"
      location = var.location
    }
    
    module "apim_identity" {
      source        = "../module-az-useridentity"
      name          = "apim"
      resourcegroup = module.hub_rg.name  # Same as APIM
    }
    ```
    
    Benefits:
    - Logical grouping of related resources
    - Easier to manage permissions (RG-level RBAC)
    - Clear ownership and lifecycle
    - Simplified cleanup (delete RG removes all)
    
    Option 2: Shared Identities Resource Group
    ```hcl
    # Separate RG for all identities
    module "identities_rg" {
      source   = "../module-az-resource-group"
      name     = "jc-identities-rg"
      location = var.location
    }
    
    # All identities in one place
    module "apim_identity" {
      resourcegroup = module.identities_rg.name
    }
    module "appgwy_identity" {
      resourcegroup = module.identities_rg.name
    }
    ```
    
    Benefits:
    - Centralized identity management
    - Consistent RBAC across all identities
    - Easier to audit all identities
    - Good for large deployments with many identities
    
    Drawbacks:
    - Less clear relationship to resources
    - More complex cleanup (can't delete with resource RG)
    - Additional RG to manage
    
    Current Infrastructure Pattern:
    This infrastructure uses Option 1 (identity with resource):
    - apim-identity in hub RG (with APIM)
    - appgwy-identity in hub RG (with App Gateway)
    - Clear ownership and lifecycle
    - Simpler management
    
    Access Control:
    Resource group RBAC affects identity management:
    - Contributor on RG: Can create/delete identities
    - Reader on RG: Can view identities
    - Owner on RG: Can manage identities and RBAC
    
    Lifecycle Management:
    - Deleting resource group deletes identity
    - Plan carefully if resources depend on identity
    - Consider impact before RG deletion
    - May want to move identity out before deleting RG
    
    Cross-Resource Group Usage:
    Identity in one RG can be used by resources in other RGs:
    ```hcl
    # Identity in hub RG
    module "apim_identity" {
      resourcegroup = "jc-hub-rg"
    }
    
    # APIM in different RG using the identity
    resource "azurerm_api_management" "apim" {
      resource_group_name = "jc-prod-rg"
      identity {
        type         = "UserAssigned"
        identity_ids = [module.apim_identity.identity-id]
      }
    }
    # This works, but less clear organization
    ```
    
    Migration Considerations:
    - Cannot move identity between resource groups
    - Must recreate identity in new RG
    - Update all resources using the identity
    - Re-assign all RBAC roles to new identity
    - Plan migrations carefully
  EOT
  type        = string
}