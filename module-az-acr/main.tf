# ==========================================
# Azure Container Registry (ACR) Resource
# ==========================================
# This module creates a centralized container registry that serves as:
# - The single source of truth for all container images
# - Integration point between CI/CD pipelines and AKS clusters
# - Secure repository with RBAC-based access control
#
# Architecture Integration:
# Hub (ACR) ← CI/CD Pipeline (VMSS Build Agents - AcrPush)
#     ↓
# Spoke AKS Clusters (AcrPull role for image pulling)
#
# Image Lifecycle:
# 1. Build agents push images to ACR (AcrPush role)
# 2. Images tagged with version/environment (dev, uat, prod)
# 3. AKS clusters pull images during deployment (AcrPull role)
# 4. Retention policies can clean old images (optional)
#
# Security Model:
# - Admin account disabled (no username/password authentication)
# - All access via Azure AD and managed identities
# - RBAC roles: AcrPush (build agents), AcrPull (AKS)
# - No public anonymous access
# - Optional: Restrict network access to specific VNets/IPs
# ==========================================

resource "azurerm_container_registry" "acr" {
  name                = var.name
  resource_group_name = var.resourcegroup
  location            = var.location
  sku                 = var.sku
  
  # ==========================================
  # Security Configuration
  # ==========================================
  # Admin account disabled for security best practices
  # All authentication via Azure AD and managed identities
  admin_enabled       = false
  
  # ==========================================
  # Availability Configuration
  # ==========================================
  # Zone redundancy disabled (available only in Premium SKU)
  # Enable for Premium SKU in production for higher availability
  zone_redundancy_enabled = false
  
  # ==========================================
  # Network Access Configuration
  # ==========================================
  # Public network access enabled for simplicity
  # Can be restricted to:
  # - Specific VNets via private endpoints
  # - Specific IP ranges via firewall rules
  # - Private endpoint only (disable public access)
  public_network_access_enabled = true

  tags = var.tags
}