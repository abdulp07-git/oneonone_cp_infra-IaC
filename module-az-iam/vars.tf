# ==========================================
# IAM (Identity and Access Management) Module Variables
# ==========================================
# This module creates Azure AD groups and assigns RBAC roles for:
# - Azure Container Registry (ACR) access
# - Azure Kubernetes Service (AKS) cluster administration
#
# Purpose:
# Provides centralized identity management for containerized applications:
# 1. ACR Reader Group: Grants users/SPs ability to pull container images
# 2. AKS Admin Group: Grants users cluster admin access via Azure RBAC
#
# Security Design:
# - Group-based access control (easier to manage than individual assignments)
# - Principle of least privilege (separate read and admin groups)
# - Azure AD integration for centralized identity
# - Audit trail through Azure AD logs
#
# Usage Pattern:
# 1. Create Azure AD groups (acr-reader, aks-admin)
# 2. Add users/service principals to groups
# 3. Assign Azure RBAC roles to groups
# 4. Users inherit permissions through group membership
#
# Benefits:
# - Simplified user management (add/remove from group vs individual roles)
# - Consistent permissions across team members
# - Easy to audit who has what access
# - Supports just-in-time access via group membership changes
# ==========================================

variable "name" {
  description = <<-EOT
    Name prefix for Azure AD security groups.
    
    Creates two groups:
    1. {name}-acr-reader: For ACR pull access
    2. {name}-aks-admin: For AKS cluster admin access
    
    Examples:
    - name = "jc-dev" creates:
      - jc-dev-acr-reader
      - jc-dev-aks-admin
    
    - name = "jc-uat" creates:
      - jc-uat-acr-reader
      - jc-uat-aks-admin
    
    Naming Convention:
    - Include environment in name for clarity
    - Helps identify which groups belong to which environment
    - Makes Azure AD group list more organized
    
    Group Visibility:
    - Groups appear in Azure AD portal
    - Searchable by name in Azure RBAC assignments
    - Listed in user's "My Groups" in Azure portal
  EOT
  type        = string
  default     = ""
}

variable "acr_id" {
  description = <<-EOT
    Resource ID of the Azure Container Registry.
    
    Format:
    /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.ContainerRegistry/registries/{acr-name}
    
    This ACR will have AcrPull role assigned to the acr-reader group.
    
    Usage:
    - Taken from module-az-acr output: acr_id
    - Should point to the shared ACR in hub (jcapp2025)
    
    Example:
    ```hcl
    module "hub_iam" {
      source = "../module-az-iam"
      name   = "jc-dev"
      acr_id = module.app_acr.acr_id  # From hub ACR module
      # ... other variables
    }
    ```
    
    ACR Access Pattern:
    1. Developer added to jc-dev-acr-reader group
    2. Group has AcrPull role on ACR
    3. Developer can: docker pull jcapp2025.azurecr.io/app:latest
    4. Developer cannot: docker push (no write permission)
    
    Why Group Assignment vs Direct:
    - Adding/removing users from group is faster
    - No need to reassign roles when people join/leave
    - Consistent permissions for all group members
    - Easier audit trail
  EOT
  type        = string
  default     = ""
}

variable "acr_readers" {
  description = <<-EOT
    List of Azure AD object IDs to add to ACR reader group.
    
    Object IDs can be:
    1. User Principal IDs:
       - Individual Azure AD users
       - Format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
       - Found in: Azure AD → Users → User → Object ID
    
    2. Service Principal IDs:
       - Azure AD application registrations
       - Used by CI/CD pipelines, applications
       - Format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
       - Found in: Azure AD → App registrations → App → Object ID
    
    3. Managed Identity IDs:
       - System-assigned or user-assigned identities
       - Used by Azure services
       - Format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
       - Found in: Resource → Identity → Object ID
    
    Example:
    ```hcl
    acr_readers = [
      "12345678-1234-1234-1234-123456789012",  # Developer 1
      "23456789-2345-2345-2345-234567890123",  # Developer 2
      "34567890-3456-3456-3456-345678901234"   # CI/CD Service Principal
    ]
    ```
    
    Permissions Granted:
    - Pull images from ACR (docker pull)
    - List repositories and tags
    - Read image manifests
    
    Permissions NOT Granted:
    - Push images (docker push)
    - Delete images or tags
    - Modify ACR settings
    
    Common Members:
    - Development team members (for local testing)
    - CI/CD service principals (for deployments)
    - AKS kubelet identity (added separately, not via this list)
    - Automated testing systems
    
    Best Practices:
    - Use service principals for automation, not user accounts
    - Rotate service principal credentials regularly
    - Review group membership quarterly
    - Remove access when no longer needed
    
    Note: Leave empty list if no members to add initially
  EOT
  type        = list(string)
  default     = []
}

variable "aks_id" {
  description = <<-EOT
    Resource ID of the Azure Kubernetes Service cluster.
    
    Format:
    /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.ContainerService/managedClusters/{aks-name}
    
    This AKS cluster will have "Azure Kubernetes Service Cluster Admin Role" 
    assigned to the aks-admin group.
    
    Usage:
    - Taken from module-az-aks output: aks_id
    - Points to AKS cluster in spoke environment
    
    Example:
    ```hcl
    module "spoke_iam" {
      source = "../module-az-iam"
      name   = "jc-dev"
      aks_id = module.spoke_aks.aks_id  # From spoke AKS module
      # ... other variables
    }
    ```
    
    Cluster Admin Role Capabilities:
    - Full kubectl access to cluster
    - Can view/modify all resources in all namespaces
    - Can create/delete namespaces
    - Can modify RBAC within cluster
    - Can access cluster via: az aks get-credentials
    
    Access Pattern:
    1. Admin added to jc-dev-aks-admin group
    2. Group has Cluster Admin role on AKS
    3. Admin runs: az aks get-credentials --name jc-dev-aks --resource-group jc-dev-rg
    4. Admin can run all kubectl commands
    
    Security Considerations:
    - Cluster Admin is highly privileged
    - Limit membership to essential personnel
    - Consider namespace-specific roles for developers
    - Enable audit logging for admin actions
    - Use just-in-time access where possible
  EOT
  type        = string
  default     = ""
}

variable "aks_admins" {
  description = <<-EOT
    List of Azure AD object IDs to add to AKS admin group.
    
    Object IDs can be:
    1. User Principal IDs:
       - DevOps engineers, SREs, platform admins
       - Format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
       - Found in: Azure AD → Users → User → Object ID
    
    2. Service Principal IDs:
       - CI/CD pipelines that need cluster admin access
       - Automation tools (Terraform, Ansible)
       - Format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
       - Found in: Azure AD → App registrations → App → Object ID
    
    Example:
    ```hcl
    aks_admins = [
      "12345678-1234-1234-1234-123456789012",  # DevOps Lead
      "23456789-2345-2345-2345-234567890123",  # SRE Engineer
      "34567890-3456-3456-3456-345678901234"   # Deployment Pipeline SP
    ]
    ```
    
    Permissions Granted:
    - Full cluster admin access (all namespaces)
    - Can deploy workloads to any namespace
    - Can view/modify cluster configuration
    - Can access secrets and configmaps
    - Can manage RBAC within cluster
    
    Access Method:
    ```bash
    # Get cluster credentials
    az aks get-credentials --resource-group jc-dev-rg --name jc-dev-aks
    
    # Verify access
    kubectl auth can-i '*' '*' --all-namespaces  # Should return "yes"
    
    # Full kubectl access
    kubectl get pods --all-namespaces
    kubectl apply -f deployment.yaml
    kubectl delete namespace test
    ```
    
    Who Should Be Admin:
    ✓ Platform/Infrastructure team
    ✓ DevOps engineers responsible for cluster
    ✓ Break-glass emergency access accounts
    ✓ CI/CD pipelines for deployments
    
    Who Should NOT Be Admin:
    ✗ Application developers (use namespace roles)
    ✗ QA/Testing teams (use read-only access)
    ✗ External contractors (use limited roles)
    ✗ Service accounts for applications (use pod identity)
    
    Alternative Approaches:
    For developers, consider namespace-scoped roles:
    ```bash
    # Grant developer edit access to specific namespace
    kubectl create rolebinding dev-edit \
      --clusterrole=edit \
      --user=developer@example.com \
      --namespace=dev-apps
    ```
    
    Best Practices:
    - Minimize admin group membership
    - Use namespace-scoped roles for application teams
    - Enable Azure AD conditional access policies
    - Require MFA for admin access
    - Monitor admin actions via Azure Monitor
    - Review membership monthly
    - Remove access immediately when role changes
    
    Security Notes:
    - Cluster Admin bypasses all RBAC within cluster
    - Can access all secrets (database passwords, API keys)
    - Can modify network policies and security settings
    - Actions are logged in AKS activity logs
    
    Note: Leave empty list if no members to add initially
  EOT
  type        = list(string)
  default     = []
}