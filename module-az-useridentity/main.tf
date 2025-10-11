# ==========================================
# User-Assigned Managed Identity
# ==========================================
# Creates a standalone managed identity that can be shared across
# multiple Azure resources for authentication without credentials.
#
# What is a Managed Identity:
# A managed identity is an Azure AD service principal with an
# automatically managed lifecycle. It provides Azure services with
# an identity for authenticating to other Azure resources.
#
# Key Characteristics:
# - No credentials to manage (no passwords, keys, or secrets)
# - Azure automatically rotates credentials
# - Works with any Azure service supporting Azure AD authentication
# - Free (no cost for identity itself)
# - Secure (credentials never exposed)
#
# User-Assigned vs System-Assigned:
# ┌──────────────────────────────────────────────────────────┐
# │ System-Assigned Managed Identity                         │
# │ ├─ Tied to resource lifecycle                           │
# │ ├─ Created when identity enabled on resource            │
# │ ├─ Deleted when resource is deleted                     │
# │ ├─ Cannot be shared across resources                    │
# │ └─ Example: AKS cluster identity, VM identity           │
# └──────────────────────────────────────────────────────────┘
#
# ┌──────────────────────────────────────────────────────────┐
# │ User-Assigned Managed Identity (THIS MODULE)             │
# │ ├─ Independent lifecycle                                │
# │ ├─ Created as standalone resource                       │
# │ ├─ Persists when resources deleted                      │
# │ ├─ Can be shared across multiple resources              │
# │ └─ Example: APIM identity, App Gateway identity         │
# └──────────────────────────────────────────────────────────┘
#
# Usage Pattern in This Infrastructure:
#
# 1. APIM Identity (API Management):
# ┌────────────────────────────────────────────────────────┐
# │ Create Identity                                        │
# │ module "apim_identity" {                               │
# │   source        = "../module-az-useridentity"          │
# │   name          = "apim"                               │
# │   location      = var.location                         │
# │   resourcegroup = module.hub_rg.name                   │
# │ }                                                      │
# └────────────────────────────────────────────────────────┘
#                          ▼
# ┌────────────────────────────────────────────────────────┐
# │ Assign Permissions                                     │
# │ # Key Vault Secrets User                               │
# │ module "apim_kv_access" {                              │
# │   source    = "../module-az-role-assignment"           │
# │   object_id = module.apim_identity.identity-principle-id│
# │   scope_id  = var.keyvault_id                          │
# │   role      = "Key Vault Secrets User"                 │
# │ }                                                      │
# └────────────────────────────────────────────────────────┘
#                          ▼
# ┌────────────────────────────────────────────────────────┐
# │ Use in APIM                                            │
# │ resource "azurerm_api_management" "apim" {             │
# │   identity {                                           │
# │     type         = "UserAssigned"                      │
# │     identity_ids = [module.apim_identity.identity-id]  │
# │   }                                                    │
# │ }                                                      │
# └────────────────────────────────────────────────────────┘
#                          ▼
# ┌────────────────────────────────────────────────────────┐
# │ APIM Accesses Key Vault                                │
# │ - APIM requests certificate from Key Vault             │
# │ - Azure AD authenticates APIM using managed identity   │
# │ - Key Vault validates identity has permission          │
# │ - Certificate returned to APIM                         │
# │ - No credentials in APIM configuration                 │
# └────────────────────────────────────────────────────────┘
#
# 2. App Gateway Identity:
# Similar pattern for Application Gateway to access Key Vault
# for SSL certificates without storing certificate passwords.
#
# Authentication Flow:
# ┌─────────────────────────────────────────────────────────┐
# │ 1. Service (APIM) needs to access resource (Key Vault) │
# └─────────────────────────────────────────────────────────┘
#                          ▼
# ┌─────────────────────────────────────────────────────────┐
# │ 2. Service requests token from Azure AD                │
# │    - Identifies itself using managed identity          │
# │    - Specifies target resource (Key Vault)             │
# └─────────────────────────────────────────────────────────┘
#                          ▼
# ┌─────────────────────────────────────────────────────────┐
# │ 3. Azure AD validates identity                          │
# │    - Checks identity exists and is active              │
# │    - Verifies service is configured to use identity    │
# └─────────────────────────────────────────────────────────┘
#                          ▼
# ┌─────────────────────────────────────────────────────────┐
# │ 4. Azure AD issues access token                         │
# │    - Token includes identity claims                    │
# │    - Token has expiration (default 1 hour)             │
# │    - Token scoped to target resource                   │
# └─────────────────────────────────────────────────────────┘
#                          ▼
# ┌─────────────────────────────────────────────────────────┐
# │ 5. Service presents token to target resource           │
# │    - Calls Key Vault API with token                    │
# └─────────────────────────────────────────────────────────┘
#                          ▼
# ┌─────────────────────────────────────────────────────────┐
# │ 6. Target resource validates token                      │
# │    - Verifies token signature                          │
# │    - Checks token not expired                          │
# │    - Validates audience matches                        │
# └─────────────────────────────────────────────────────────┘
#                          ▼
# ┌─────────────────────────────────────────────────────────┐
# │ 7. Target resource checks RBAC                          │
# │    - Identity has "Key Vault Secrets User" role?       │
# │    - Role assigned at Key Vault scope?                 │
# └─────────────────────────────────────────────────────────┘
#                          ▼
# ┌─────────────────────────────────────────────────────────┐
# │ 8. Access granted or denied                             │
# │    - If authorized: Return secret                      │
# │    - If not: Return 403 Forbidden                      │
# └─────────────────────────────────────────────────────────┘
#
# Advantages Over Service Principals:
#
# Service Principal (Traditional Approach):
# ✗ Need to create credential (password or certificate)
# ✗ Store credential securely (Key Vault, config)
# ✗ Rotate credential regularly (manual process)
# ✗ Risk of credential leak in logs/code
# ✗ Additional management overhead
#
# Managed Identity (This Approach):
# ✓ No credentials to create or store
# ✓ Azure handles credential rotation automatically
# ✓ Cannot leak credentials (never exposed)
# ✓ Simplified management
# ✓ Better security posture
#
# Supported Azure Services (Partial List):
# - API Management (APIM)
# - Application Gateway
# - Azure Functions
# - App Service / Web Apps
# - Logic Apps
# - Azure Container Instances
# - Azure Kubernetes Service (AKS)
# - Virtual Machines
# - Virtual Machine Scale Sets
# - Azure Data Factory
# - Azure Databricks
# ==========================================

resource "azurerm_user_assigned_identity" "identity" {
  name                = "${var.name}-identity"
  location            = var.location
  resource_group_name = var.resourcegroup
}

# ==========================================
# Identity Properties
# ==========================================
# After creation, the identity has:
#
# 1. Principal ID (Object ID):
#    - Unique identifier in Azure AD
#    - Format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
#    - Used for RBAC role assignments
#    - Output: module.identity.identity-principle-id
#
# 2. Client ID (Application ID):
#    - Another unique identifier
#    - Used in some authentication scenarios
#    - Format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
#    - Less commonly used than Principal ID
#
# 3. Tenant ID:
#    - Azure AD tenant where identity lives
#    - Same as subscription's tenant
#    - Used for multi-tenant scenarios
#
# 4. Resource ID:
#    - Full Azure resource identifier
#    - Format: /subscriptions/{sub}/resourceGroups/{rg}/providers/Microsoft.ManagedIdentity/userAssignedIdentities/{name}
#    - Used to attach identity to resources
#    - Output: module.identity.identity-id
# ==========================================

# ==========================================
# Post-Creation Steps
# ==========================================
# After creating the identity:
#
# Step 1: Assign RBAC Roles
# Grant the identity permissions to access other resources:
# ```hcl
# # Example: Grant Key Vault access
# module "identity_kv_access" {
#   source    = "../module-az-role-assignment"
#   object_id = module.apim_identity.identity-principle-id
#   scope_id  = var.keyvault_id
#   role      = "Key Vault Secrets User"
# }
#
# # Example: Grant Storage access
# module "identity_storage_access" {
#   source    = "../module-az-role-assignment"
#   object_id = module.apim_identity.identity-principle-id
#   scope_id  = var.storage_account_id
#   role      = "Storage Blob Data Reader"
# }
# ```
#
# Step 2: Attach to Resource
# Configure the resource to use this identity:
# ```hcl
# # APIM Example
# resource "azurerm_api_management" "apim" {
#   # ... other configuration
#   identity {
#     type         = "UserAssigned"
#     identity_ids = [module.apim_identity.identity-id]
#   }
# }
#
# # App Gateway Example
# resource "azurerm_application_gateway" "appgw" {
#   # ... other configuration
#   identity {
#     type         = "UserAssigned"
#     identity_ids = [module.appgwy_identity.identity-id]
#   }
# }
# ```
#
# Step 3: Use Identity in Resource Configuration
# Reference identity when accessing other resources:
# ```hcl
# # APIM custom domain with Key Vault certificate
# resource "azurerm_api_management_custom_domain" "domain" {
#   api_management_id = azurerm_api_management.apim.id
#   
#   gateway {
#     host_name                    = "api.example.com"
#     key_vault_certificate_id     = var.certificate_secret_id
#     # APIM uses managed identity to access Key Vault
#     # No certificate password needed
#   }
# }
# ```
# ==========================================

# ==========================================
# Verification
# ==========================================
# After creation, verify the identity:
#
# Azure Portal:
# 1. Navigate to: Resource Groups → {resource-group}
# 2. Find resource: {name}-identity (type: Managed Identity)
# 3. Click on identity
# 4. View Properties:
#    - Principal ID (for RBAC assignments)
#    - Client ID
#    - Tenant ID
# 5. Click "Azure role assignments"
#    - View what permissions identity has
#
# Azure CLI:
# ```bash
# # Show identity details
# az identity show \
#   --resource-group jc-default-hub-rg \
#   --name apim-identity \
#   --query "{Name:name, PrincipalId:principalId, ClientId:clientId}" \
#   --output table
#
# # List role assignments for identity
# PRINCIPAL_ID=$(az identity show \
#   --resource-group jc-default-hub-rg \
#   --name apim-identity \
#   --query principalId -o tsv)
#
# az role assignment list \
#   --assignee $PRINCIPAL_ID \
#   --query "[].{Role:roleDefinitionName, Scope:scope}" \
#   --output table
#
# # List resources using this identity
# # (No direct CLI command - check in portal or resource configs)
# ```
#
# Test Identity Access:
# ```bash
# # If identity has Key Vault access, test from APIM
# # APIM will automatically use managed identity
# # Check APIM can load certificates from Key Vault
#
# # Check identity can access resource
# # Use Azure AD token request (advanced)
# az account get-access-token \
#   --resource "https://vault.azure.net" \
#   --query accessToken -o tsv
# # Note: This gets YOUR token, not identity's token
# # Identity tokens obtained automatically by Azure services
# ```
# ==========================================

# ==========================================
# Troubleshooting
# ==========================================
# Common Issues:
#
# Issue 1: Identity Cannot Access Resource
# Symptoms:
# - 403 Forbidden errors
# - "Identity not authorized" messages
# - Resource access denied
#
# Solutions:
# 1. Check RBAC assignment exists:
#    ```bash
#    az role assignment list --assignee {principal_id}
#    ```
# 2. Verify correct role assigned:
#    - Key Vault Secrets User (not Reader)
#    - Correct scope (Key Vault, not RG)
# 3. Wait for RBAC propagation (5-10 minutes)
# 4. Check resource attached to identity:
#    ```bash
#    # For APIM
#    az apim show \
#      --resource-group {rg} \
#      --name {apim} \
#      --query identity
#    ```
#
# Issue 2: Resource Not Using Identity
# Symptoms:
# - Authentication failures
# - Asking for credentials
# - Service principal errors
#
# Solutions:
# 1. Verify identity attached to resource
# 2. Check identity type is "UserAssigned"
# 3. Verify identity_ids list includes this identity
# 4. Restart resource if needed
#
# Issue 3: Multiple Identities Conflict
# Symptoms:
# - Inconsistent authentication
# - Wrong identity used
#
# Solutions:
# 1. Check resource has single identity (usually)
# 2. Verify correct identity ID in config
# 3. Remove unused identities
# 4. Use system-assigned OR user-assigned, not both
#
# Issue 4: Identity Deleted Accidentally
# Symptoms:
# - Resources fail to authenticate
# - Identity not found errors
#
# Solutions:
# 1. Recreate identity (different Principal ID)
# 2. Reassign all RBAC roles
# 3. Update all resources using the identity
# 4. Test all integrations
# 5. Consider soft delete protection (if available)
# ==========================================

# ==========================================
# Best Practices
# ==========================================
# Identity Management:
# ✓ Use descriptive names (apim-identity, not mi-001)
# ✓ Document which resources use each identity
# ✓ Follow principle of least privilege for roles
# ✓ Regularly audit role assignments
# ✓ Use separate identities for different purposes
# ✓ Tag identities with purpose and owner
#
# Security:
# ✓ Grant minimum required permissions only
# ✓ Assign roles at narrowest scope possible
# ✓ Review access quarterly
# ✓ Remove unused identities
# ✓ Monitor identity usage via Azure AD logs
# ✓ Alert on suspicious authentication patterns
#
# Operations:
# ✓ Document identity dependencies
# ✓ Test identity access after creation
# ✓ Plan for identity lifecycle
# ✓ Consider impact before deleting identity
# ✓ Keep Terraform state secure (contains IDs)
# ✓ Use consistent naming across environments
#
# Architecture:
# ✓ Prefer managed identities over service principals
# ✓ Use user-assigned for shared access
# ✓ Use system-assigned for single-resource access
# ✓ Plan identity strategy early in design
# ✓ Document authentication flows
# ✓ Consider multi-region identity needs
# ==========================================