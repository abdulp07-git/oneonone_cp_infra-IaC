# ==========================================
# Resource Group Module
# ==========================================
# This module creates an Azure Resource Group, the fundamental organizational
# unit for Azure resources.
#
# Resource Group Purpose:
# - Logical container for grouping related resources
# - Lifecycle management (delete RG → delete all resources)
# - Access control boundary (RBAC at RG level)
# - Policy enforcement scope
# - Cost allocation and tracking
# - Deployment target for ARM/Terraform
#
# Organization Strategy in This Infrastructure:
#
# 1. Hub Resource Group (jc-default-hub-rg):
#    Resources:
#    - Hub VNet and subnets
#    - Azure Firewall and public IPs
#    - VPN Gateway
#    - Azure Bastion
#    - Application Gateway
#    - API Management
#    - Prometheus and Grafana
#    - WAF Policy
#    
#    Purpose: Centralized networking and shared services
#    Lifecycle: Long-lived, rarely deleted
#
# 2. Spoke Resource Groups (per environment):
#    Dev (jc-dev-spoke-rg):
#    - Dev spoke VNet
#    - Dev AKS cluster
#    - Dev PostgreSQL database
#    - Dev VMs (RabbitMQ, MongoDB)
#    - Dev storage accounts
#    
#    UAT (jc-uat-spoke-rg):
#    - UAT spoke VNet
#    - UAT AKS cluster
#    - UAT PostgreSQL database
#    - UAT VMs (RabbitMQ, MongoDB)
#    - UAT storage accounts
#    
#    Purpose: Environment isolation and resource organization
#    Lifecycle: Can be deleted and recreated for testing
#
# 3. Common Resource Group (jc-infra-common-rg):
#    Resources:
#    - Common VNet
#    - SonarQube VM
#    - HashiCorp Vault VM
#    - Terraform state storage account
#    - Azure Key Vault (secrets, certificates)
#    - VM image templates
#    
#    Purpose: Cross-environment shared services
#    Lifecycle: Long-lived, contains critical infrastructure
#
# Resource Group Benefits:
#
# 1. Lifecycle Management:
#    - Deploy entire environment with one command
#    - Delete entire environment in one operation
#    - Useful for ephemeral test environments
#
# 2. Access Control (RBAC):
#    - Grant permissions at RG level
#    - Example: Dev team → Contributor on dev-spoke-rg
#    - Example: Ops team → Reader on all RGs
#    - Inherited by all resources in RG
#
# 3. Cost Tracking:
#    - Filter cost reports by resource group
#    - Set budgets per resource group
#    - Identify cost by environment or purpose
#    - Chargeback to teams/projects
#
# 4. Policy Enforcement:
#    - Apply Azure Policies at RG level
#    - Example: Enforce tags on all resources
#    - Example: Restrict VM sizes in dev RGs
#    - Example: Require encryption at rest
#
# 5. Resource Organization:
#    - Group related resources logically
#    - Easy to find and manage resources
#    - Clear ownership and responsibility
#    - Simplifies troubleshooting
#
# Deletion Behavior:
# - Deleting resource group deletes ALL resources within it
# - Cannot be undone (no soft delete)
# - Some resources may have deletion protection
# - Locks can prevent accidental deletion
#
# Resource Group Locks:
# - CanNotDelete: Prevent RG and resource deletion
# - ReadOnly: Prevent modifications
# - Applied separately, not in this module
# - Recommended for production RGs
#
# Cross-Resource-Group References:
# - Resources can reference resources in other RGs
# - Example: Spoke VNet peers with hub VNet (different RGs)
# - Example: Spoke AKS uses hub ACR (different RGs)
# - Use resource IDs for cross-RG references
# ==========================================

resource "azurerm_resource_group" "rg" {
  name     = var.name
  location = var.location
  tags     = var.tags
}