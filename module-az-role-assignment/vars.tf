# ==========================================
# Azure RBAC Role Assignment Variables
# ==========================================
# This module assigns Azure built-in roles to principals (identities)
# at specific scopes (subscriptions, resource groups, or resources).
#
# Azure RBAC (Role-Based Access Control):
# Controls access to Azure resources through role assignments.
# Each assignment has three components:
# 1. Who: Principal (user, group, service principal, managed identity)
# 2. What: Role (defines permissions like read, write, delete)
# 3. Where: Scope (subscription, resource group, or specific resource)
#
# Common Use Cases in This Infrastructure:
# 1. AKS → ACR Access:
#    - Principal: AKS kubelet managed identity
#    - Role: AcrPull
#    - Scope: Azure Container Registry
#    - Purpose: Allow AKS to pull container images
#
# 2. App Gateway → Key Vault:
#    - Principal: App Gateway user-assigned identity
#    - Role: Key Vault Secrets User
#    - Scope: Key Vault
#    - Purpose: Read SSL certificates
#
# 3. AKS → Monitoring:
#    - Principal: AKS cluster managed identity
#    - Role: Monitoring Metrics Publisher
#    - Scope: Prometheus workspace
#    - Purpose: Send metrics to Azure Monitor
#
# 4. Bastion VM → AKS:
#    - Principal: Bastion VM system identity
#    - Role: Azure Kubernetes Service Cluster Admin Role
#    - Scope: AKS cluster
#    - Purpose: kubectl access for administration
#
# 5. Grafana → Prometheus:
#    - Principal: Grafana managed identity
#    - Role: Monitoring Reader
#    - Scope: Prometheus workspace
#    - Purpose: Query metrics for visualization
#
# Role Assignment Hierarchy:
# ┌─────────────────────────────────────────────────────┐
# │ Subscription                                        │
# │ ├─ Resource Group                                   │
# │ │  ├─ Resource (AKS, ACR, etc.)                    │
# │ │  │  └─ Sub-resource (node pool, replica)         │
# └─────────────────────────────────────────────────────┘
#
# Inheritance:
# - Roles assigned at higher scope inherit to lower scopes
# - Subscription role → applies to all resource groups
# - Resource group role → applies to all resources in group
# - Resource role → applies only to that resource
#
# Best Practices:
# - Use least privilege principle
# - Assign roles at narrowest scope possible
# - Use groups for user access, managed identities for services
# - Document role assignments with clear purpose
# - Regularly review and audit assignments
# ==========================================

variable "object_id" {
  description = <<-EOT
    Object ID (Principal ID) of the identity receiving the role assignment.
    
    This is the unique identifier for the principal in Azure AD.
    Format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx (GUID)
    
    Principal Types:
    
    1. User:
       - Azure AD user account
       - Found in: Azure AD → Users → {user} → Object ID
       - Example: john.doe@company.com → 12345678-1234-1234-1234-123456789012
       - Use for: Individual access to resources
    
    2. Group:
       - Azure AD security group
       - Found in: Azure AD → Groups → {group} → Object ID
       - Example: DevOps-Team → 23456789-2345-2345-2345-234567890123
       - Use for: Team-based access management
    
    3. Service Principal:
       - Azure AD application registration
       - Found in: Azure AD → App registrations → {app} → Object ID
       - Example: CI/CD Pipeline → 34567890-3456-3456-3456-345678901234
       - Use for: Application authentication and automation
    
    4. System-Assigned Managed Identity:
       - Automatically created with Azure resource
       - Found in: Resource → Identity → Object (principal) ID
       - Example: AKS cluster identity → 45678901-4567-4567-4567-456789012345
       - Use for: Azure service-to-service authentication
       - Lifecycle: Tied to resource (deleted with resource)
    
    5. User-Assigned Managed Identity:
       - Standalone identity resource
       - Found in: Identity resource → Properties → Principal ID
       - Example: AppGw identity → 56789012-5678-5678-5678-567890123456
       - Use for: Shared identity across multiple resources
       - Lifecycle: Independent of resources using it
    
    How to Find Object ID:
    
    Azure Portal:
    1. Navigate to the identity resource
    2. Look for "Object ID" or "Principal ID"
    3. Copy the GUID value
    
    Azure CLI - User:
    ```bash
    az ad user show \
      --id john.doe@company.com \
      --query objectId -o tsv
    ```
    
    Azure CLI - Group:
    ```bash
    az ad group show \
      --group DevOps-Team \
      --query objectId -o tsv
    ```
    
    Azure CLI - Service Principal:
    ```bash
    # Using application ID
    az ad sp show \
      --id <app-id> \
      --query objectId -o tsv
    ```
    
    Azure CLI - Managed Identity:
    ```bash
    # For system-assigned identity
    az aks show \
      --resource-group jc-dev-rg \
      --name jc-dev-aks \
      --query identity.principalId -o tsv
    
    # For user-assigned identity
    az identity show \
      --resource-group jc-default-hub-rg \
      --name apim-identity \
      --query principalId -o tsv
    ```
    
    Common Sources in This Infrastructure:
    
    From AKS Module:
    ```hcl
    # AKS cluster identity
    object_id = module.spoke_aks.principal_id
    
    # AKS kubelet identity (for ACR pull)
    object_id = module.spoke_aks.kubelet-identity
    ```
    
    From Identity Module:
    ```hcl
    # App Gateway or APIM identity
    object_id = module.appgwy_identity.identity-principle-id
    ```
    
    From Monitoring Module:
    ```hcl
    # Grafana identity
    object_id = module.monitoring.grafana_monitoring_principle_id
    ```
    
    From Bastion VM Module:
    ```hcl
    # VM system identity
    object_id = module.hub_bastion_vm.principal_id
    ```
    
    From Hub Config (for spoke modules):
    ```hcl
    # Reading from hub outputs
    object_id = local.hub_config.hubbastionvmid
    object_id = local.hub_config.grafana_monitoring_principle_id
    ```
    
    Troubleshooting:
    
    Invalid Object ID Error:
    - Verify GUID format is correct (8-4-4-4-12 hex digits)
    - Check identity exists in Azure AD
    - For managed identities, ensure resource has identity enabled
    - Object ID changes if resource is recreated
    
    Permission Denied:
    - Terraform service principal needs permissions to assign roles
    - Requires Owner or User Access Administrator role at scope
    - Check: az role assignment list --assignee {terraform-sp-id}
    
    Identity Not Found:
    - For managed identities, ensure resource is created first
    - Use depends_on if needed to ensure creation order
    - System-assigned identities only exist after resource creation
    
    Common Mistakes:
    ✗ Using Application ID instead of Object ID (service principals)
    ✓ Always use Object ID (Principal ID)
    
    ✗ Using Client ID instead of Object ID (managed identities)
    ✓ Use Principal ID from identity.principalId
    
    ✗ Hardcoding Object IDs in configuration
    ✓ Reference from module outputs
    
    Security Notes:
    - Object IDs are not secrets but should be documented
    - Track which identities have which roles
    - Regularly audit role assignments
    - Remove assignments when resources are deleted
  EOT
  type        = string
  default     = ""
}

variable "scope_id" {
  description = <<-EOT
    Azure resource ID defining the scope where the role is assigned.
    
    The scope determines where the role's permissions apply.
    More specific scopes follow the principle of least privilege.
    
    Scope Levels (from broadest to narrowest):
    
    1. Subscription Scope:
       Format: /subscriptions/{subscription-id}
       Example: /subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514
       Effect: Role applies to all resources in subscription
       Use when: Broad access needed (rare in production)
    
    2. Resource Group Scope:
       Format: /subscriptions/{sub-id}/resourceGroups/{rg-name}
       Example: /subscriptions/.../resourceGroups/jc-dev-rg
       Effect: Role applies to all resources in resource group
       Use when: Team needs access to all resources in environment
    
    3. Resource Scope (Most Common):
       Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/{type}/{name}
       Example: /subscriptions/.../resourceGroups/jc-dev-rg/providers/Microsoft.ContainerRegistry/registries/jcapp2025
       Effect: Role applies only to specific resource
       Use when: Service needs access to specific resource (best practice)
    
    4. Sub-Resource Scope (Rarely Used):
       Format: {resource-id}/{sub-resource-type}/{sub-resource-name}
       Example: {aks-id}/agentPools/defaultpool
       Effect: Role applies only to sub-resource
       Use when: Very granular permissions needed
    
    Common Scopes in This Infrastructure:
    
    ACR (Container Registry):
    ```hcl
    # Full resource ID
    scope_id = module.app_acr.acr_id
    # /subscriptions/.../providers/Microsoft.ContainerRegistry/registries/jcapp2025
    
    # Used for: AKS kubelet to pull images (AcrPull role)
    ```
    
    AKS Cluster:
    ```hcl
    # Full resource ID
    scope_id = module.spoke_aks.aks_id
    # /subscriptions/.../providers/Microsoft.ContainerService/managedClusters/jc-dev-aks
    
    # Used for:
    # - Bastion VM cluster admin access
    # - Grafana monitoring reader access
    # - VMSS deployment access
    ```
    
    AKS Subnet:
    ```hcl
    # Subnet resource ID
    scope_id = module.spoke_subnet.subnet_out["aks-subnet"].id
    # /subscriptions/.../providers/Microsoft.Network/virtualNetworks/.../subnets/aks-subnet
    
    # Used for: AKS Network Contributor role
    ```
    
    Prometheus Workspace:
    ```hcl
    # Monitoring workspace ID
    scope_id = module.monitoring.prometheus_workspace_id
    # /subscriptions/.../providers/Microsoft.Monitor/accounts/jc-dev-prometheus
    
    # Used for:
    # - AKS Monitoring Metrics Publisher
    # - Grafana Monitoring Reader
    ```
    
    Log Analytics Workspace:
    ```hcl
    # Workspace ID
    scope_id = module.monitoring.log_analytics_workspace_id
    # /subscriptions/.../providers/Microsoft.OperationalInsights/workspaces/jc-dev-logs
    
    # Used for: AKS Log Analytics Contributor
    ```
    
    Key Vault:
    ```hcl
    # Key Vault ID (hardcoded for shared KV)
    scope_id = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
    
    # Used for:
    # - APIM to read certificates (Key Vault Secrets User)
    # - App Gateway to read certificates (Key Vault Certificate User)
    ```
    
    How to Get Scope ID:
    
    From Terraform Module Outputs:
    ```hcl
    # Most common - reference module outputs
    scope_id = module.resource.resource_id
    
    # Examples:
    scope_id = module.spoke_aks.aks_id
    scope_id = module.app_acr.acr_id
    scope_id = module.monitoring.prometheus_workspace_id
    ```
    
    Azure Portal:
    1. Navigate to the resource
    2. Click "Properties"
    3. Copy "Resource ID"
    4. Format: /subscriptions/{sub}/resourceGroups/{rg}/providers/{type}/{name}
    
    Azure CLI:
    ```bash
    # Get resource ID
    az resource show \
      --resource-group jc-dev-rg \
      --name jc-dev-aks \
      --resource-type Microsoft.ContainerService/managedClusters \
      --query id -o tsv
    
    # Get subscription ID
    az account show --query id -o tsv
    
    # Get resource group ID
    az group show \
      --name jc-dev-rg \
      --query id -o tsv
    ```
    
    Scope Best Practices:
    
    ✓ Assign at resource level when possible (narrowest scope)
    ```hcl
    # Good: Specific resource
    scope_id = module.spoke_aks.aks_id
    role     = "Monitoring Reader"
    ```
    
    ✗ Avoid subscription-level assignments for services
    ```hcl
    # Bad: Too broad
    scope_id = "/subscriptions/{var.subscription_id}"
    role     = "Contributor"
    ```
    
    ✓ Use resource group for team access
    ```hcl
    # Good: Team gets access to all resources in dev environment
    scope_id = "/subscriptions/.../resourceGroups/jc-dev-rg"
    role     = "Reader"
    ```
    
    Inheritance Examples:
    
    If assigned at resource group level:
    ```
    Scope: /subscriptions/.../resourceGroups/jc-dev-rg
    Role: Reader
    
    Applies to:
    ✓ All VNets in jc-dev-rg
    ✓ All AKS clusters in jc-dev-rg
    ✓ All storage accounts in jc-dev-rg
    ✓ All resources in jc-dev-rg
    
    Does NOT apply to:
    ✗ Resources in jc-uat-rg
    ✗ Resources in other subscriptions
    ```
    
    If assigned at resource level:
    ```
    Scope: /subscriptions/.../registries/jcapp2025
    Role: AcrPull
    
    Applies to:
    ✓ Only this specific ACR (jcapp2025)
    
    Does NOT apply to:
    ✗ Other ACRs in same resource group
    ✗ Other resources in resource group
    ```
    
    Troubleshooting:
    
    Role Assignment Failed:
    - Verify scope ID format is correct
    - Check resource exists (use: az resource show --ids {scope_id})
    - Ensure Terraform SP has permissions at scope
    - Verify subscription ID in scope matches current subscription
    
    Permissions Not Working After Assignment:
    - Allow 5-10 minutes for propagation
    - Principal may need to refresh token (logout/login)
    - Verify assignment exists: az role assignment list --scope {scope_id}
    - Check for deny assignments blocking access
    
    Cannot Assign Role:
    - Terraform SP needs Owner or User Access Administrator role
    - Check: az role assignment list --assignee {terraform-sp-id} --scope {scope_id}
    - May need permissions at parent scope (RG or subscription)
    
    Wrong Scope Used:
    - Double-check module output being referenced
    - Use Azure Portal to verify resource ID format
    - Test with: az role assignment create --scope {scope_id} --help
  EOT
  type        = string
  default     = ""
}

variable "role" {
  description = <<-EOT
    Name of the Azure built-in role to assign.
    
    Azure RBAC includes many built-in roles with predefined permissions.
    Always use built-in roles when possible (instead of custom roles).
    
    Common Roles Used in This Infrastructure:
    
    Container Registry Roles:
    ┌──────────────────────────────────────────────────────┐
    │ AcrPull                                              │
    │ - Pull images from registry                         │
    │ - List repositories and tags                        │
    │ - Used by: AKS kubelet identity                     │
    │ - Scope: ACR resource                               │
    └──────────────────────────────────────────────────────┘
    
    ┌──────────────────────────────────────────────────────┐
    │ AcrPush                                              │
    │ - All AcrPull permissions                           │
    │ - Push images to registry                           │
    │ - Delete images                                     │
    │ - Used by: CI/CD pipelines (VMSS identity)          │
    │ - Scope: ACR resource                               │
    └──────────────────────────────────────────────────────┘
    
    Kubernetes Roles:
    ┌──────────────────────────────────────────────────────┐
    │ Azure Kubernetes Service Cluster Admin Role         │
    │ - Full kubectl access to cluster                    │
    │ - Can modify all resources in all namespaces        │
    │ - Can create/delete namespaces                      │
    │ - Used by: Bastion VM, VMSS for deployments         │
    │ - Scope: AKS cluster resource                       │
    └──────────────────────────────────────────────────────┘
    
    ┌──────────────────────────────────────────────────────┐
    │ Azure Kubernetes Service Cluster User Role          │
    │ - Get cluster credentials                           │
    │ - Requires additional RBAC within cluster           │
    │ - Used by: Developers (with namespace roles)        │
    │ - Scope: AKS cluster resource                       │
    └──────────────────────────────────────────────────────┘
    
    Networking Roles:
    ┌──────────────────────────────────────────────────────┐
    │ Network Contributor                                  │
    │ - Manage virtual networks                           │
    │ - Join VNets, modify routes, NSGs                   │
    │ - Used by: AKS cluster identity                     │
    │ - Scope: AKS subnet                                 │
    └──────────────────────────────────────────────────────┘
    
    Monitoring Roles:
    ┌──────────────────────────────────────────────────────┐
    │ Monitoring Reader                                    │
    │ - Read metrics and logs                             │
    │ - View monitoring data                              │
    │ - Used by: Grafana to read Prometheus data          │
    │ - Scope: Prometheus workspace, AKS cluster          │
    └──────────────────────────────────────────────────────┘
    
    ┌──────────────────────────────────────────────────────┐
    │ Monitoring Metrics Publisher                         │
    │ - Publish metrics to Azure Monitor                  │
    │ - Send custom metrics                               │
    │ - Used by: AKS to send Prometheus metrics           │
    │ - Scope: Prometheus workspace                       │
    └──────────────────────────────────────────────────────┘
    
    ┌──────────────────────────────────────────────────────┐
    │ Log Analytics Contributor                            │
    │ - Read and write log data                           │
    │ - Manage workspaces                                 │
    │ - Used by: AKS container insights (OTEL)            │
    │ - Scope: Log Analytics workspace                    │
    └──────────────────────────────────────────────────────┘
    
    Key Vault Roles:
    ┌──────────────────────────────────────────────────────┐
    │ Key Vault Secrets User                               │
    │ - Read secret contents                              │
    │ - List secrets                                      │
    │ - Used by: APIM, App Gateway                        │
    │ - Scope: Key Vault resource                         │
    └──────────────────────────────────────────────────────┘
    
    ┌──────────────────────────────────────────────────────┐
    │ Key Vault Certificate User                           │
    │ - Read certificate contents                         │
    │ - Used by: APIM, App Gateway for SSL                │
    │ - Scope: Key Vault resource                         │
    └──────────────────────────────────────────────────────┘
    
    General Management Roles (Use Sparingly):
    ┌──────────────────────────────────────────────────────┐
    │ Reader                                               │
    │ - View all resources                                │
    │ - Cannot modify anything                            │
    │ - Used by: Monitoring, auditing                     │
    │ - Scope: Resource group or subscription             │
    └──────────────────────────────────────────────────────┘
    
    ┌──────────────────────────────────────────────────────┐
    │ Contributor                                          │
    │ - Create and manage resources                       │
    │ - Cannot grant access to others                     │
    │ - Used by: Service principals for automation        │
    │ - Scope: Usually resource group                     │
    └──────────────────────────────────────────────────────┘
    
    ┌──────────────────────────────────────────────────────┐
    │ Owner                                                │
    │ - Full access including RBAC management             │
    │ - Can grant access to others                        │
    │ - Used by: Break-glass accounts only                │
    │ - Scope: Resource group (not subscription)          │
    └──────────────────────────────────────────────────────┘
    
    How to Find Available Roles:
    
    Azure CLI - List All Roles:
    ```bash
    az role definition list --query "[].{Name:roleName, Description:description}" -o table
    ```
    
    Azure CLI - Search for Specific Role:
    ```bash
    # Search for Kubernetes roles
    az role definition list \
      --query "[?contains(roleName, 'Kubernetes')].roleName" -o table
    
    # Search for ACR roles
    az role definition list \
      --query "[?contains(roleName, 'Acr')].roleName" -o table
    
    # Search for Key Vault roles
    az role definition list \
      --query "[?contains(roleName, 'Key Vault')].roleName" -o table
    ```
    
    Azure CLI - Get Role Details:
    ```bash
    az role definition list \
      --name "AcrPull" \
      --query "[].{Name:roleName, Description:description, Permissions:permissions[0].actions}"
    ```
    
    Usage Examples in This Infrastructure:
    
    Example 1 - AKS to ACR:
    ```hcl
    module "aks_acr_pull" {
      source    = "../module-az-role-assignment"
      object_id = module.spoke_aks.kubelet-identity
      scope_id  = module.app_acr.acr_id
      role      = "AcrPull"
    }
    # Allows AKS nodes to pull container images
    ```
    
    Example 2 - Grafana to Prometheus:
    ```hcl
    module "grafana_monitoring" {
      source    = "../module-az-role-assignment"
      object_id = module.monitoring.grafana_monitoring_principle_id
      scope_id  = module.monitoring.prometheus_workspace_id
      role      = "Monitoring Reader"
    }
    # Allows Grafana to query Prometheus metrics
    ```
    
    Example 3 - AKS to Network:
    ```hcl
    module "aks_network" {
      source    = "../module-az-role-assignment"
      object_id = module.spoke_aks.principal_id
      scope_id  = module.spoke_subnet.subnet_out["aks-subnet"].id
      role      = "Network Contributor"
    }
    # Allows AKS to manage network resources
    ```
    
    Example 4 - APIM to Key Vault:
    ```hcl
    module "apim_kv_secrets" {
      source    = "../module-az-role-assignment"
      object_id = module.apim_identity.identity-principle-id
      scope_id  = "/subscriptions/.../vaults/jc-infra-secrets-kv"
      role      = "Key Vault Secrets User"
    }
    # Allows APIM to read secrets from Key Vault
    ```
    
    Role Selection Guidelines:
    
    ✓ Use most restrictive role that meets requirements
    - AcrPull instead of AcrPush if only pulling
    - Monitoring Reader instead of Contributor
    - Key Vault Secrets User instead of Key Vault Administrator
    
    ✓ Prefer specific roles over general roles
    - AcrPull instead of Contributor on ACR
    - Monitoring Reader instead of Reader on subscription
    
    ✗ Avoid overly permissive roles
    - Don't use Owner unless absolutely necessary
    - Don't use Contributor when specific role exists
    - Don't assign at broad scope (subscription) when narrow scope works
    
    Troubleshooting:
    
    Role Name Not Found:
    ```bash
    # Verify exact role name
    az role definition list --name "AcrPull"
    
    # Names are case-sensitive and must match exactly
    # ✓ "AcrPull" 
    # ✗ "ACR Pull"
    # ✗ "acrpull"
    ```
    
    Insufficient Permissions After Assignment:
    - Verify role has required permissions:
      ```bash
      az role definition list --name "{role}" --query "[].permissions"
      ```
    - Check for deny assignments blocking access
    - Wait 5-10 minutes for propagation
    - Principal may need to refresh credentials
    
    Cannot Assign Role:
    - Terraform SP needs permissions to assign this role
    - Requires Owner or User Access Administrator at scope
    - Some roles require additional permissions to assign
    
    Custom Roles:
    - This module only supports built-in roles
    - For custom roles, use full role definition ID
    - Custom roles should be created separately
    - Document custom role purpose and permissions
  EOT
  type        = string
  default     = ""
}