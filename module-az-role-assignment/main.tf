# ==========================================
# Azure RBAC Role Assignment
# ==========================================
# This module creates an Azure role assignment that grants permissions
# to a principal (identity) at a specific scope (resource/RG/subscription).
#
# Azure RBAC Overview:
# Azure Role-Based Access Control (RBAC) provides fine-grained access
# management for Azure resources. It uses role assignments to grant
# permissions following the principle of least privilege.
#
# Role Assignment Components:
# ┌─────────────────────────────────────────────────────────┐
# │ Role Assignment                                         │
# │                                                         │
# │ WHO (Principal/Object ID)                               │
# │ ├─ User: john.doe@company.com                          │
# │ ├─ Group: DevOps-Team                                  │
# │ ├─ Service Principal: CI/CD Pipeline                   │
# │ └─ Managed Identity: AKS cluster                       │
# │                                                         │
# │ WHAT (Role Definition)                                  │
# │ ├─ Built-in: AcrPull, Network Contributor, etc.       │
# │ └─ Custom: Organization-specific roles                 │
# │                                                         │
# │ WHERE (Scope)                                           │
# │ ├─ Subscription: /subscriptions/{id}                   │
# │ ├─ Resource Group: /subscriptions/{id}/resourceGroups  │
# │ └─ Resource: /.../providers/{type}/{name}              │
# └─────────────────────────────────────────────────────────┘
#
# How RBAC Works:
# 1. Identity (principal) attempts to access resource
# 2. Azure checks all role assignments for that principal
# 3. If any assignment grants required permission at scope → Allow
# 4. If no assignment grants permission → Deny
# 5. Explicit deny assignments always take precedence
#
# Scope Inheritance:
# Permissions assigned at higher scope automatically apply to lower scopes:
# 
# Subscription
#   ├── Resource Group A
#   │   ├── AKS Cluster
#   │   └── Storage Account
#   └── Resource Group B
#       └── Virtual Network
#
# If assigned "Reader" at Subscription:
# → Can read all RGs and all resources in subscription
#
# If assigned "Reader" at Resource Group A:
# → Can read AKS and Storage in RG A only
# → Cannot read resources in RG B
#
# If assigned "Reader" on AKS Cluster:
# → Can read only that specific AKS cluster
# → Cannot read Storage or other resources
#
# Common Use Cases in This Infrastructure:
#
# 1. AKS → ACR Image Pull:
# ┌───────────────────────────────────────────────┐
# │ Principal: AKS kubelet managed identity       │
# │ Role: AcrPull                                 │
# │ Scope: Azure Container Registry               │
# │ Result: AKS can pull container images         │
# └───────────────────────────────────────────────┘
#
# 2. Monitoring Integration:
# ┌───────────────────────────────────────────────┐
# │ Principal: AKS cluster managed identity       │
# │ Role: Monitoring Metrics Publisher            │
# │ Scope: Prometheus workspace                   │
# │ Result: AKS sends metrics to Prometheus       │
# └───────────────────────────────────────────────┘
#
# 3. Grafana Visualization:
# ┌───────────────────────────────────────────────┐
# │ Principal: Grafana managed identity           │
# │ Role: Monitoring Reader                       │
# │ Scope: Prometheus workspace                   │
# │ Result: Grafana queries metrics for dashboards│
# └───────────────────────────────────────────────┘
#
# 4. Key Vault Certificate Access:
# ┌───────────────────────────────────────────────┐
# │ Principal: APIM user-assigned identity        │
# │ Role: Key Vault Secrets User                  │
# │ Scope: Key Vault                              │
# │ Result: APIM reads SSL certificates           │
# └───────────────────────────────────────────────┘
#
# 5. AKS Network Management:
# ┌───────────────────────────────────────────────┐
# │ Principal: AKS cluster managed identity       │
# │ Role: Network Contributor                     │
# │ Scope: AKS subnet                             │
# │ Result: AKS manages NICs, routes, IPs         │
# └───────────────────────────────────────────────┘
#
# 6. Admin Access to AKS:
# ┌───────────────────────────────────────────────┐
# │ Principal: Bastion VM system identity         │
# │ Role: AKS Cluster Admin Role                  │
# │ Scope: AKS cluster                            │
# │ Result: kubectl access from bastion           │
# └───────────────────────────────────────────────┘
#
# Role Assignment Lifecycle:
# 1. Create: Terraform creates assignment
# 2. Propagate: Azure replicates globally (5-10 minutes)
# 3. Active: Principal can use permissions
# 4. Update: Changing role recreates assignment
# 5. Delete: Terraform deletes, access revoked immediately
#
# Best Practices:
# ✓ Use least privilege: Assign minimum required permissions
# ✓ Use narrowest scope: Prefer resource over RG, RG over subscription
# ✓ Use managed identities: Avoid service principals where possible
# ✓ Use groups for users: Easier management than individual assignments
# ✓ Document assignments: Why does this identity need this permission?
# ✓ Regular audits: Review and remove unnecessary assignments
#
# Security Considerations:
# - Role assignments are not secrets but should be documented
# - Overly permissive assignments create security risks
# - Monitor for unexpected assignments (security alerts)
# - Use Azure Policy to prevent high-privilege assignments
# - Enable activity logging for assignment changes
# ==========================================

resource "azurerm_role_assignment" "role-assign" {
  # ==========================================
  # Scope: Where the permissions apply
  # ==========================================
  # The Azure resource ID defining the boundary of permissions
  # Can be subscription, resource group, or specific resource
  #
  # Examples:
  # - Subscription: /subscriptions/{sub-id}
  # - Resource Group: /subscriptions/{sub-id}/resourceGroups/{rg}
  # - Resource: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/{type}/{name}
  #
  # Narrower scope = better security (principle of least privilege)
  scope                = var.scope_id
  
  # ==========================================
  # Role: What permissions are granted
  # ==========================================
  # Name of Azure built-in role (e.g., "AcrPull", "Contributor")
  # Role defines which actions the principal can perform
  #
  # Common roles:
  # - AcrPull: Pull container images
  # - AcrPush: Push container images  
  # - Network Contributor: Manage network resources
  # - Monitoring Reader: Read monitoring data
  # - Monitoring Metrics Publisher: Send metrics
  # - Key Vault Secrets User: Read secrets
  # - Azure Kubernetes Service Cluster Admin Role: Full kubectl access
  #
  # View all roles: az role definition list
  role_definition_name = var.role
  
  # ==========================================
  # Principal: Who receives the permissions
  # ==========================================
  # Object ID (Principal ID) of the identity
  # Can be user, group, service principal, or managed identity
  #
  # Examples:
  # - User: Azure AD user object ID
  # - Group: Azure AD group object ID
  # - Service Principal: App registration object ID
  # - System-Assigned MI: Resource's identity.principalId
  # - User-Assigned MI: Identity resource's principalId
  #
  # Find object ID:
  # - Portal: Identity → Properties → Object ID
  # - CLI: az ad user/group/sp show --id {id} --query objectId
  # - Managed Identity: az {resource} show --query identity.principalId
  principal_id         = var.object_id
}
