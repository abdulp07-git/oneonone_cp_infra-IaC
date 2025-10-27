# ==========================================
# Azure Container Registry Outputs
# ==========================================
# Exports ACR resource ID for use in RBAC role assignments
# and integration with other modules.
#
# Usage in other modules:
# - IAM module: Assigns AcrPull/AcrPush roles to identities
# - AKS module: References ACR for image pulling configuration
# - Monitoring: Tracks registry metrics and diagnostics
#
# The ACR ID is used as the scope for role assignments:
# - VMSS identity → AcrPush role (for pushing images)
# - AKS kubelet identity → AcrPull role (for pulling images)
# - Developer groups → Reader role (for viewing images)
# ==========================================

output "acr_id" {
  description = <<-EOT
    The resource ID of the Azure Container Registry.
    
    Used for:
    - RBAC role assignments (scope for AcrPull/AcrPush roles)
    - Diagnostic settings configuration
    - Monitoring and alerting integration
    - Cross-module references
    
    Format: /subscriptions/{subscriptionId}/resourceGroups/{resourceGroup}/providers/Microsoft.ContainerRegistry/registries/{registryName}
    
    Example usage:
    - Grant AKS cluster AcrPull access: scope = module.acr.acr_id
    - Grant build agents AcrPush access: scope = module.acr.acr_id
  EOT
  value = azurerm_container_registry.acr.id
}