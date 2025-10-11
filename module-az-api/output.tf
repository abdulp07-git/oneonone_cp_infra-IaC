# ==========================================
# Azure API Management API Outputs
# ==========================================
# Exports the API name for use in dependent modules that need
# to reference this API definition.
#
# The API name is required by:
# - module-az-api-operation: To create operations under this API
# - module-az-api-operation-policy: To apply policies to operations
# - Monitoring and diagnostics: To track API-specific metrics
# - Other APIs: For cross-API references (if needed)
#
# Output Usage Pattern:
# 1. This module creates the API and outputs its name
# 2. Operation module references: module.hub-api.api-name
# 3. Policy module uses same reference to apply policies
#
# This creates a dependency chain:
# API Creation → Operations Creation → Policy Assignment
#
# The name output ensures operations and policies are created
# only after the API exists, preventing race conditions.
# ==========================================

output "api-name" {
  description = <<-EOT
    The name of the created API in APIM.
    
    This output is used by dependent modules to reference the API:
    
    1. module-az-api-operation uses this to create operations:
       - Specifies which API the operation belongs to
       - Creates the parent-child relationship
       - Example: api_name = module.hub-api.api-name
    
    2. module-az-api-operation-policy uses this to apply policies:
       - Identifies the API for policy attachment
       - Ensures policies are applied to correct operations
       - Example: api_name = module.hub-api.api-name
    
    3. Monitoring and logging:
       - Filter metrics and logs by API name
       - Track API-specific performance
       - Debug routing issues
    
    The output value matches the input var.name exactly.
    
    Dependency flow:
    module.hub-api.api-name → 
      module.hub-api-operation.api_name → 
        module.hub-api-policy.api_name
    
    Example usage in other modules:
module "hub-api-operation" {
  source    = "../module-az-api-operation"
  api-name  = module.hub-api.api-name  # ← Uses this output
  apim-name = module.hub_apim.apim-name
  # ... other vars
}
  EOT
  value = azurerm_api_management_api.api.name
}