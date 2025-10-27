
# ==========================================
# ACR Reader Group and Role Assignment
# ==========================================
# Creates an Azure AD security group for ACR pull access
# and assigns the AcrPull role to the group.
#
# Purpose:
# Provides developers and CI/CD pipelines read-only access to
# container images in Azure Container Registry.
#
# Access Pattern:
# 1. Users/SPs added to group
# 2. Group has AcrPull role on ACR
# 3. Members can pull images: docker pull jcapp2025.azurecr.io/app:tag
#
# Why Group-Based Access:
# - Easier to manage than individual role assignments
# - Single point of access control
# - Simplified onboarding/offboarding
# - Better audit trail
# ==========================================

# ==========================================
# Get Current Azure AD Configuration
# ==========================================
# Required to set group owner (Terraform SP)

data "azuread_client_config" "current" {}

# ACR Reader Security Group
# ==========================================
# Azure AD group for users/SPs that need to pull container images
#
# Group Properties:
# - Security-enabled (not mail-enabled)
# - Can be used for RBAC assignments
# - Visible in Azure AD portal
# - Searchable in Azure RBAC UI

resource "azuread_group" "acr-reader" {
  display_name     = "${var.name}-acr-reader"
  security_enabled = true

  owners = [
    data.azuread_client_config.current.object_id
  ]
  members = var.acr_readers
}

# ==========================================
# ACR Pull Role Assignment
# ==========================================
# Grants AcrPull role to the group on the specified ACR
#
# AcrPull Role Permissions:
# ✓ Can: docker pull (download images)
# ✓ Can: List repositories and tags
# ✓ Can: Read image manifests and metadata
# ✗ Cannot: docker push (upload images)
# ✗ Cannot: Delete images or tags
# ✗ Cannot: Modify ACR settings
#
# Assignment Propagation:
# - Role assignment is immediate
# - Token refresh may take a few minutes
# - Test with: az acr login --name jcapp2025
resource "azurerm_role_assignment" "role-assign" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azuread_group.acr-reader.object_id
}
