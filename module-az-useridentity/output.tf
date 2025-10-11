# ==========================================
# User-Assigned Managed Identity Outputs
# ==========================================
# Exports the identity's resource ID and principal ID for use
# in other modules to attach the identity to resources and
# assign RBAC permissions.

# ==========================================
# Identity Resource ID
# ==========================================
# Full Azure resource identifier for the managed identity
# Used to attach this identity to Azure resources
output "identity-id" {
  description = <<-EOT
    Resource ID of the user-assigned managed identity.
    
    Format:
    /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.ManagedIdentity/userAssignedIdentities/{name}
    
    This ID is used to attach the identity to Azure resources that need it.
    
    Usage Pattern - Attach to Resource:
    
    APIM Example:
    ```hcl
    # Create identity
    module "apim_identity" {
      source        = "../module-az-useridentity"
      name          = "apim"
      location      = var.location
      resourcegroup = module.hub_rg.name
    }
    
    # Use identity in APIM
    resource "azurerm_api_management" "apim" {
      name                = "jc-dev-apim"
      location            = var.location
      resource_group_name = module.hub_rg.name
      publisher_name      = "Company"
      publisher_email     = "admin@company.com"
      sku_name            = "Developer_1"
      
      # Attach managed identity
      identity {
        type         = "UserAssigned"
        identity_ids = [module.apim_identity.identity-id]  # This output
      }
    }
    ```
    
    App Gateway Example:
    ```hcl
    # Create identity
    module "appgwy_identity" {
      source        = "../module-az-useridentity"
      name          = "appgwy"
      location      = var.location
      resourcegroup = module.hub_rg.name
    }
    
    # Use identity in App Gateway
    resource "azurerm_application_gateway" "appgw" {
      name                = "jc-dev-appgw"
      resource_group_name = module.hub_rg.name
      location            = var.location
      
      # Attach managed identity
      identity {
        type         = "UserAssigned"
        identity_ids = [module.appgwy_identity.identity-id]  # This output
      }
      
      # ... other configuration
    }
    ```
    
    Multiple Identities:
    A resource can use multiple user-assigned identities:
    ```hcl
    identity {
      type         = "UserAssigned"
      identity_ids = [
        module.identity1.identity-id,
        module.identity2.identity-id,
        module.identity3.identity-id
      ]
    }
    ```
    
    However, best practice is usually one identity per resource
    unless there's a specific need for multiple.
    
    Identity Types:
    - "UserAssigned": Use user-assigned managed identity
    - "SystemAssigned": Use system-assigned managed identity
    - "SystemAssigned, UserAssigned": Use both types
    
    Verification After Attachment:
    
    Azure Portal:
    1. Navigate to resource (APIM, App Gateway, etc.)
    2. Click "Identity" in left menu
    3. Click "User assigned" tab
    4. Should see attached identity listed
    
    Azure CLI - Check APIM:
    ```bash
    # View identity configuration
    az apim show \
      --resource-group jc-default-hub-rg \
      --name jc-dev-apim \
      --query "identity.{Type:type, Identities:userAssignedIdentities}" \
      --output json
    
    # Should show:
    {
      "Type": "UserAssigned",
      "Identities": {
        "/subscriptions/.../userAssignedIdentities/apim-identity": {
          "principalId": "xxx-xxx-xxx",
          "clientId": "yyy-yyy-yyy"
        }
      }
    }
    ```
    
    Azure CLI - Check App Gateway:
    ```bash
    # View identity configuration
    az network application-gateway show \
      --resource-group jc-default-hub-rg \
      --name jc-dev-appgw \
      --query "identity.{Type:type, Identities:userAssignedIdentities}" \
      --output json
    ```
    
    Common Issues:
    
    Issue 1: Identity ID Not Accepted
    - Verify identity exists: az identity show --ids {identity-id}
    - Check format is correct (full resource ID)
    - Ensure identity in same subscription as resource
    - Verify no typos in identity name
    
    Issue 2: Resource Shows No Identity
    - Verify Terraform applied successfully
    - Check resource supports managed identities
    - View resource in portal to confirm
    - May need to restart resource
    
    Issue 3: Authentication Still Fails
    - Identity attached but no permissions granted
    - Need to assign RBAC roles to Principal ID
    - Use identity-principle-id output for RBAC
    - Wait 5-10 minutes for RBAC propagation
  EOT
  value       = azurerm_user_assigned_identity.identity.id
}

# ==========================================
# Identity Principal ID (Object ID)
# ==========================================
# The unique Azure AD identifier for this identity
# Used for assigning RBAC roles and permissions
output "identity-principle-id" {
  description = <<-EOT
    Principal ID (Object ID) of the user-assigned managed identity.
    
    This is the identity's unique identifier in Azure Active Directory.
    Format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx (GUID)
    
    This ID is used for:
    1. Assigning Azure RBAC roles
    2. Granting access to resources
    3. Configuring access policies (Key Vault)
    4. Auditing and monitoring
    
    Usage Pattern - Grant Permissions:
    
    Example 1: Grant Key Vault Access
    ```hcl
    # Create identity
    module "apim_identity" {
      source        = "../module-az-useridentity"
      name          = "apim"
      location      = var.location
      resourcegroup = module.hub_rg.name
    }
    
    # Grant Key Vault Secrets User role
    module "apim_kv_secrets" {
      source    = "../module-az-role-assignment"
      object_id = module.apim_identity.identity-principle-id  # This output
      scope_id  = var.keyvault_id
      role      = "Key Vault Secrets User"
    }
    
    # Grant Key Vault Certificate User role
    module "apim_kv_certs" {
      source    = "../module-az-role-assignment"
      object_id = module.apim_identity.identity-principle-id  # This output
      scope_id  = var.keyvault_id
      role      = "Key Vault Certificate User"
    }
    ```
    
    Example 2: Grant Storage Access
    ```hcl
    # Create identity
    module "service_identity" {
      source        = "../module-az-useridentity"
      name          = "backup-service"
      location      = var.location
      resourcegroup = module.hub_rg.name
    }
    
    # Grant storage access
    module "identity_storage_read" {
      source    = "../module-az-role-assignment"
      object_id = module.service_identity.identity-principle-id
      scope_id  = var.storage_account_id
      role      = "Storage Blob Data Reader"
    }
    ```
    
    Example 3: Grant ACR Access
    ```hcl
    # Create identity
    module "app_identity" {
      source        = "../module-az-useridentity"
      name          = "app-service"
      location      = var.location
      resourcegroup = module.app_rg.name
    }
    
    # Grant ACR pull access
    module "identity_acr_pull" {
      source    = "../module-az-role-assignment"
      object_id = module.app_identity.identity-principle-id
      scope_id  = var.acr_id
      role      = "AcrPull"
    }
    ```
    
    Current Infrastructure Usage:
    
    APIM Identity Permissions:
    ```hcl
    # Key Vault Secrets User
    module "apim_keyvault_secret_user" {
      source    = "../module-az-role-assignment"
      scope_id  = "/subscriptions/.../vaults/jc-infra-secrets-kv"
      object_id = module.apim_identity.identity-principle-id
      role      = "Key Vault Secrets User"
    }
    
    # Key Vault Certificate User
    module "apim_keyvault_certificates_user" {
      source    = "../module-az-role-assignment"
      scope_id  = "/subscriptions/.../vaults/jc-infra-secrets-kv"
      object_id = module.apim_identity.identity-principle-id
      role      = "Key Vault Certificate User"
    }
    ```
    
    App Gateway Identity Permissions:
    ```hcl
    # Key Vault Secrets User
    module "appgwy_keyvault_secret_user" {
      source    = "../module-az-role-assignment"
      scope_id  = "/subscriptions/.../vaults/jc-infra-secrets-kv"
      object_id = module.appgwy_identity.identity-principle-id
      role      = "Key Vault Secrets User"
    }
    
    # Key Vault Certificate User
    module "appgwy_keyvault_certificates_user" {
      source    = "../module-az-role-assignment"
      scope_id  = "/subscriptions/.../vaults/jc-infra-secrets-kv"
      object_id = module.appgwy_identity.identity-principle-id
      role      = "Key Vault Certificate User"
    }
    ```
    
    Verification of Permissions:
    
    Azure Portal:
    1. Navigate to the target resource (Key Vault, Storage, etc.)
    2. Click "Access control (IAM)"
    3. Click "Role assignments"
    4. Search for identity name (e.g., "apim-identity")
    5. Verify roles assigned
    
    Azure CLI - List Identity's Permissions:
    ```bash
    # Get principal ID
    PRINCIPAL_ID=$(az identity show \
      --resource-group jc-default-hub-rg \
      --name apim-identity \
      --query principalId -o tsv)
    
    # List all role assignments
    az role assignment list \
      --assignee $PRINCIPAL_ID \
      --query "[].{Role:roleDefinitionName, Scope:scope}" \
      --output table
    
    # Example output:
    # Role                          Scope
    # Key Vault Secrets User        /subscriptions/.../vaults/jc-infra-secrets-kv
    # Key Vault Certificate User    /subscriptions/.../vaults/jc-infra-secrets-kv
    ```
    
    Azure CLI - Check Specific Permission:
    ```bash
    # Check if identity has role on specific scope
    az role assignment list \
      --assignee $PRINCIPAL_ID \
      --scope /subscriptions/.../vaults/jc-infra-secrets-kv \
      --role "Key Vault Secrets User"
    
    # If returns data: Permission exists
    # If empty: Permission not assigned
    ```
    
    Testing Identity Access:
    
    After attaching identity and assigning permissions:
    
    Test Key Vault Access:
    - APIM should be able to load certificates without password
    - App Gateway should access certificates from Key Vault
    - Check resource logs for authentication success/failure
    
    Test Access from Resource:
    ```bash
    # For VM with managed identity
    # Login using managed identity
    az login --identity
    
    # Test access to Key Vault
    az keyvault secret show \
      --vault-name jc-infra-secrets-kv \
      --name test-secret
    
    # Should succeed if identity has permission
    ```
    
    Common Issues:
    
    Issue 1: Permission Not Working
    Solutions:
    - Wait 5-10 minutes for RBAC propagation
    - Verify role assigned at correct scope
    - Check role is correct (Secrets User not Reader)
    - Verify identity attached to resource
    - Check target resource allows managed identity access
    
    Issue 2: Multiple Identities Confusion
    Solutions:
    - Verify correct principal ID used in role assignment
    - Check resource using correct identity
    - List all identities and their permissions
    - Ensure no duplicate role assignments
    
    Issue 3: Permissions Removed Accidentally
    Solutions:
    - Check role assignment still exists
    - Re-run Terraform apply to restore
    - Check activity logs for deletion events
    - Implement Azure Policy to prevent removal
    
    Security Best Practices:
    
    ✓ Grant Minimum Required Permissions:
    - Use most restrictive role that works
    - Example: "Key Vault Secrets User" not "Contributor"
    - Assign at narrow scope (Key Vault, not Subscription)
    
    ✓ Regular Access Reviews:
    - Audit identity permissions quarterly
    - Remove unused permissions
    - Document why each permission needed
    - Review after architecture changes
    
    ✓ Monitor Identity Usage:
    - Enable diagnostic logs on resources
    - Monitor authentication events
    - Alert on permission changes
    - Track which resources use identity
    
    ✓ Separate Identities by Purpose:
    - Different identity for different purposes
    - Example: APIM identity vs App Gateway identity
    - Easier to manage permissions
    - Better security isolation
    
    ✓ Document Identity Purpose:
    - Tag identity with purpose
    - Document in README
    - Note which resources use it
    - Maintain permission inventory
    
    Advanced Usage:
    
    Key Vault Access Policies (Alternative to RBAC):
    Some resources can use access policies instead of RBAC:
    ```hcl
    # Key Vault access policy for managed identity
    resource "azurerm_key_vault_access_policy" "apim" {
      key_vault_id = var.keyvault_id
      tenant_id    = var.tenant_id
      object_id    = module.apim_identity.identity-principle-id
      
      secret_permissions = [
        "Get",
        "List"
      ]
      
      certificate_permissions = [
        "Get",
        "List"
      ]
    }
    ```
    
    However, Azure RBAC is preferred over access policies:
    - More consistent with Azure security model
    - Better integration with PIM
    - Easier to audit
    - Supports deny assignments
    
    Conditional Access:
    Managed identities can be subject to conditional access policies:
    - Require compliant device
    - IP-based restrictions
    - Risk-based policies
    - MFA requirements (for user identities)
    
    Note: Conditional access less common for service identities
    but available if needed for specific security requirements.
  EOT
  value       = azurerm_user_assigned_identity.identity.principal_id
}