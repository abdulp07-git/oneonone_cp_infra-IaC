

# ==========================================
# AKS Admin Group and Role Assignment
# ==========================================
# Creates an Azure AD security group for AKS cluster admin access
# and assigns the "Azure Kubernetes Service Cluster Admin Role".
#
# Purpose:
# Provides platform administrators full administrative access to
# the AKS cluster for management and troubleshooting.
#
# Access Pattern:
# 1. Admins added to group
# 2. Group has Cluster Admin role on AKS
# 3. Admin runs: az aks get-credentials --admin
# 4. Full kubectl access to all namespaces
#
# Security Consideration:
# This is a highly privileged role. Limit membership to:
# - Platform/Infrastructure team
# - DevOps leads
# - Break-glass emergency accounts
# - CI/CD deployment pipelines
#
# For application developers, consider namespace-scoped roles instead.
# ==========================================

# ==========================================
# AKS Admin Security Group
# ==========================================
# Azure AD group for users/SPs that need cluster admin access
#
# Group Properties:
# - Security-enabled (not mail-enabled)
# - Can be used for RBAC assignments
# - Visible in Azure AD portal
# - Members get full cluster admin privileges
resource "azuread_group" "aks-admin" {
  display_name     = "${var.name}-aks-admin"
  security_enabled = true

  owners = [
    data.azuread_client_config.current.object_id
  ]
  members = var.aks_admins
}


# ==========================================
# AKS Cluster Admin Role Assignment
# ==========================================
# Grants "Azure Kubernetes Service Cluster Admin Role" to the group
#
# Cluster Admin Role Permissions:
# ✓ Can: Full kubectl access to all namespaces
# ✓ Can: Create/delete namespaces
# ✓ Can: View/modify all resources (pods, services, secrets, etc.)
# ✓ Can: Manage RBAC within the cluster
# ✓ Can: Access via: az aks get-credentials --admin
# ✓ Can: View AKS control plane metrics
#
# Security Implications:
# - Bypasses all Kubernetes RBAC within cluster
# - Can access all secrets (database passwords, API keys)
# - Can modify security policies and network policies
# - Can delete production workloads
# - All actions logged in AKS activity logs
#
# Access Method:
# ```bash
# # Get admin credentials
# az aks get-credentials \
#   --resource-group jc-dev-rg \
#   --name jc-dev-aks \
#   --admin
#
# # Verify admin access
# kubectl auth can-i '*' '*' --all-namespaces
# # Should return: yes
#
# # Full cluster access
# kubectl get pods --all-namespaces
# kubectl get secrets --all-namespaces
# kubectl delete namespace test
# ```
#
# Alternative Access Levels (not configured in this module):
# 1. Cluster User Role:
#    - Basic cluster access
#    - Requires additional RBAC within cluster
#    - Better for namespace-scoped access
#
# 2. Namespace-scoped Roles:
#    - Edit/View roles for specific namespaces
#    - Configured via Kubernetes RoleBindings
#    - Recommended for application developers
#
# 3. Azure RBAC for Kubernetes:
#    - Granular permissions via Azure RBAC
#    - No need for cluster-side RBAC management
#    - Requires AKS Azure RBAC integration
#
# Assignment Propagation:
# - Role assignment is immediate
# - Credential refresh: az aks get-credentials --admin
# - Test with: kubectl cluster-info

resource "azurerm_role_assignment" "role-aks-admin" {
  scope                = var.aks_id
  role_definition_name = "Azure Kubernetes Service Cluster Admin Role"
  principal_id         = azuread_group.aks-admin.object_id
}
