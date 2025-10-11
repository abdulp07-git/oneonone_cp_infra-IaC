# ==========================================
# Storage Account Outputs
# ==========================================
# These outputs provide essential information for:
# - Azure Front Door origin configuration
# - Container creation in blob storage
# - Monitoring and management integrations
# - RBAC and access control assignments

# ==========================================
# Storage Account Name
# ==========================================

output "storage_account_name" {
  description = <<-EOT
    The globally unique name of the storage account.
    
    Used by:
    - module-az-spoke-frontdoor: Origin hostname configuration
    - Azure Front Door: Private link target identification
    - Container module: Parent storage account reference
    - Monitoring: Metrics and diagnostics configuration
    
    Example: "jcdevstatcstorage82025"
  EOT
  value       = azurerm_storage_account.main.name
}

# ==========================================
# Storage Account Resource ID
# ==========================================
output "storage_account_id" {
  description = <<-EOT
    Full Azure resource ID of the storage account.
    
    Used by:
    - Azure Front Door: Private link target configuration
    - module-az-container: Container creation in this storage account
    - RBAC assignments: Granting permissions to managed identities
    - Azure Policy: Compliance and governance rules
    - Diagnostic settings: Logging and monitoring setup
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Storage/storageAccounts/{name}
  EOT
  value       = azurerm_storage_account.main.id
}



# ==========================================
# Storage Account Resource Group
# ==========================================
output "storage_rg" {
  description = <<-EOT
    Resource group name where the storage account is deployed.
    
    Used by:
    - Infrastructure management scripts
    - Cost allocation and tracking
    - Resource organization and governance
    - Backup and disaster recovery procedures
    
    Helps identify which spoke environment this storage belongs to.
  EOT
  value = azurerm_storage_account.main.resource_group_name
}