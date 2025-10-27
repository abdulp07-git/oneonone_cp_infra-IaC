# ==========================================
# Resource Group Outputs
# ==========================================
# These outputs provide essential resource group information for
# dependent resources that need to be deployed within the RG

# ==========================================
# Resource Group Name
# ==========================================
output "name" {
  description = <<-EOT
    Name of the resource group.
    
    Used by:
    - All child resources (VNets, VMs, storage, etc.)
    - Every resource requires resource_group_name parameter
    - RBAC role assignments
    - Policy assignments
    - Monitoring and diagnostics
    
    Usage Examples:
    
    1. VNet Creation:
       module "vnet" {
         resource_group_name = module.hub_rg.name
         ...
       }
    
    2. AKS Deployment:
       module "aks" {
         resource_group_name = module.spoke_rg.name
         ...
       }
    
    3. Storage Account:
       module "storage" {
         resource_group_name = module.spoke_rg.name
         ...
       }
    
    
  EOT
  value       = azurerm_resource_group.rg.name
}

# ==========================================
# Resource Group Location
# ==========================================
output "location" {
  description = <<-EOT
    Azure region where the resource group is created.
    
    Used by:
    - Child resources that should be in same region
    - Ensures consistency across resources
    - Default location for resources in RG
    
    Usage Examples:
    
    1. VNet in same region:
       module "vnet" {
         location            = module.hub_rg.location
         resource_group_name = module.hub_rg.name
         ...
       }
    
    2. Multiple resources inheriting location:
       module "firewall" {
         location = module.hub_rg.location
         ...
       }
       
       module "app_gateway" {
         location = module.hub_rg.location
         ...
       }
    
    Benefits:
    - Consistency: All resources in same region
    - DRY principle: Define location once
    - Easy updates: Change RG location, resources follow
    
    Note:
    - RG location is metadata only
    - Resources CAN be in different regions if needed
    - For redundancy, may deploy resources in multiple regions
  EOT
  value       = azurerm_resource_group.rg.location
}

# ==========================================
# Resource Group ID
# ==========================================
output "id" {
  description = <<-EOT
    Azure resource ID of the resource group.
    
    Format: /subscriptions/{subscription-id}/resourceGroups/{rg-name}
    
    Used by:
    - RBAC role assignments (scope parameter)
    - Azure Policy assignments
    - Resource locks
    - Cost management and billing
    - Monitoring and diagnostics
    - Cross-subscription references
    
    Usage Examples:
    
    1. RBAC Role Assignment:
       resource "azurerm_role_assignment" "contributor" {
         scope                = module.hub_rg.id
         role_definition_name = "Contributor"
         principal_id         = var.team_object_id
       }
    
    2. Resource Lock (prevents deletion):
       resource "azurerm_management_lock" "rg_lock" {
         name       = "rg-lock"
         scope      = module.hub_rg.id
         lock_level = "CanNotDelete"
         notes      = "Prevent accidental deletion"
       }
    
    3. Azure Policy Assignment:
       resource "azurerm_resource_group_policy_assignment" "example" {
         name                 = "example-policy"
         resource_group_id    = module.hub_rg.id
         policy_definition_id = var.policy_id
       }
    
    4. Cost Management Budget:
       resource "azurerm_consumption_budget_resource_group" "budget" {
         name              = "monthly-budget"
         resource_group_id = module.hub_rg.id
         amount            = 1000
         time_period {
           start_date = "2025-01-01T00:00:00Z"
         }
       }
    
    RBAC Scope Levels:
    - Management Group: Multiple subscriptions
    - Subscription: All resources in subscription
    - Resource Group: All resources in RG (this level)
    - Resource: Individual resource only
    
    The resource group ID is the most common RBAC scope
    for granting team access to environment resources.
  EOT
  value       = azurerm_resource_group.rg.id
}