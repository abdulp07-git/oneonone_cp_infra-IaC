# ==========================================
# Resource Group Configuration Variables
# ==========================================
# This module creates an Azure Resource Group, which is a logical container
# for organizing and managing related Azure resources.
#
# Resource Group Characteristics:
# - Logical boundary for resource organization
# - Defines location metadata (resources can be in different regions)
# - Enables bulk operations (delete all resources at once)
# - RBAC scope for access control
# - Tagging scope for cost allocation
# - Policy scope for governance
# - Lifecycle container (delete RG = delete all resources)
#
# Hub-Spoke Resource Group Strategy:
# 1. Hub Resource Group:
#    - Name: "jc-default-hub-rg"
#    - Contains: Firewall, gateway, APIM, Bastion, monitoring
#    - Purpose: Centralized shared services
#
# 2. Spoke Resource Groups (per environment):
#    - Dev: "jc-dev-spoke-rg"
#    - UAT: "jc-uat-spoke-rg"
#    - Contains: AKS, databases, VMs, storage per environment
#    - Purpose: Environment isolation
#
# 3. Common Resource Group:
#    - Name: "jc-infra-common-rg"
#    - Contains: SonarQube, Vault, state storage, Key Vault
#    - Purpose: Shared infrastructure services
#
# Best Practices:
# - One resource group per logical application or environment
# - Name includes purpose, environment, and "rg" suffix
# - Consistent tagging for cost tracking
# - RBAC assigned at resource group level
# - Avoid mixing production and non-production in same RG
# - Document resource group purpose
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the resource group.
    
    Naming Convention:
    - Format: "<org>-<purpose>-<env>-rg"
    - Must be unique within subscription
    - 1-90 characters
    - Alphanumerics, hyphens, underscores, periods, parentheses
    - Cannot end with period
    
    Examples:
    - "jc-default-hub-rg": Hub network resources
    - "jc-dev-spoke-rg": Dev environment resources
    - "jc-uat-spoke-rg": UAT environment resources
    - "jc-infra-common-rg": Common infrastructure
    
    Best Practices:
    - Include organization prefix (jc)
    - Include purpose or workload (hub, spoke, infra)
    - Include environment if applicable (dev, uat, prod)
    - Include "rg" suffix for clarity
    - Use consistent naming across infrastructure
    
    Purpose Identification:
    - hub: Centralized networking and shared services
    - spoke: Environment-specific application resources
    - common: Cross-environment shared infrastructure
    - infra: Core infrastructure services
  EOT
  type        = string
  default     = ""
}

variable "location" {
  description = <<-EOT
    Azure region where the resource group will be created.
    
    Important Notes:
    - Resource group location is metadata only
    - Resources within RG can be in any region
    - RG location used for storing resource group metadata
    - Does not restrict resource deployment locations
    
    Common Regions:
    - centralindia: Primary region for this infrastructure
    - southindia: Disaster recovery region
    - eastus: US East Coast
    - westeurope: Western Europe
    
    Region Selection Factors:
    - Data residency requirements
    - Latency to users
    - Service availability
    - Pricing differences
    - Compliance requirements
    
    Example:
    - RG location: centralindia
    - VNet: centralindia
    - AKS: centralindia
    - Storage (if needed): southindia
    
    All resources in same region for best performance,
    but can span regions if needed for redundancy.
  EOT
  type        = string
  default     = ""
}

variable "tags" {
  description = <<-EOT
    Map of tags to apply to the resource group.
    
    Tags for Organization and Governance:
    - Application: Application or service name
    - Owner: Team or individual responsible
    - Stack: hub, spoke, common
    - Environment: dev, uat, prod
    - ManagedBy: terraform, manual
    - CostCenter: For cost allocation and chargeback
    - Project: Project or initiative name
    - Criticality: High, Medium, Low
    
    Tag Benefits:
    1. Cost Management:
       - Track spending by application, environment, team
       - Chargeback to cost centers
       - Budget alerts by tag
    
    2. Resource Organization:
       - Filter resources in portal by tag
       - Group related resources
       - Search and inventory
    
    3. Automation:
       - Policy enforcement based on tags
       - Automated lifecycle actions
       - Backup policies by criticality
    
    4. Governance:
       - Compliance tracking
       - Owner identification
       - Change management
    
    Tag Inheritance:
    - Some resources inherit RG tags automatically
    - Others require explicit tagging
    - Best practice: Tag at both RG and resource level
    
    Example:
    tags = {
      Application = "jcapp"
      Owner       = "enfin"
      Stack       = "hub"
      Environment = "production"
      ManagedBy   = "terraform"
      CostCenter  = "IT-Infrastructure"
      Criticality = "High"
    }
    
    Common Tags in This Infrastructure:
    - Application: "jcapp" (consistent across all)
    - Owner: "enfin" (infrastructure team)
    - Stack: "hub", "spoke", "common"
    - Environment: Workspace name (dev, uat, default-hub)
    - ManagedBy: "terraform" (all IaC managed)
  EOT
  type        = map(string)
  default     = {}
}