# ==========================================
# Virtual Network Configuration Variables
# ==========================================
# This module creates an Azure Virtual Network (VNet) that serves as the
# foundation for network isolation and connectivity.
#
# VNet Role in Hub-Spoke Architecture:
# 1. Hub VNet:
#    - Centralized services (firewall, gateway, monitoring)
#    - Shared resources across all spokes
#    - CIDR: 10.55.0.0/16 (65,536 addresses)
#
# 2. Spoke VNets:
#    - Environment-specific resources (AKS, databases, VMs)
#    - Isolated per environment (dev, uat, prod)
#    - Dev CIDR: 10.56.0.0/16
#    - UAT CIDR: 10.57.0.0/16
#
# 3. Common VNet:
#    - Shared infrastructure (SonarQube, Vault, templates)
#    - CIDR: 10.75.0.0/16
#
# Key Concepts:
# - VNet provides network isolation boundary
# - Subnets divide VNet into logical segments
# - CIDR blocks must not overlap for peering
# - VNet peering enables cross-VNet communication
# - Private DNS zones integrate with VNets
#
# Network Design Principles:
# - Non-overlapping CIDR ranges across all VNets
# - Sufficient address space for future growth
# - Logical subnet allocation (/20 or /24 subnets)
# - Reserved ranges for Azure services
# ==========================================
variable "name" {
  description = <<-EOT
    Name of the virtual network.
    
    Naming Convention:
    - Hub: "jc-default-hub-vnet"
    - Spoke: "jc-<environment>-spoke-vnet" (e.g., "jc-dev-spoke-vnet")
    - Common: "jc-common-vnet"
    
    The name should clearly indicate:
    - Project/organization prefix
    - Environment or purpose
    - Resource type (vnet)
    
    Best practices:
    - Use consistent naming across infrastructure
    - Include environment identifier
    - Keep names concise but descriptive
    - Use lowercase and hyphens
  EOT
  type    = string
  default = ""
}

variable "location" {
  description = <<-EOT
    Azure region where the VNet will be created.
    
    Considerations:
    - All resources in VNet should be in same region
    - Choose region closest to users for lowest latency
    - Consider data residency requirements
    - Verify service availability in region
    
    Common regions:
    - centralindia: Primary region for this infrastructure
    - southindia: Alternative region for DR
    - eastus: US East Coast
    - westeurope: Western Europe
    
    VNet peering works across regions (global VNet peering)
  EOT
  type    = string
  default = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group name where the VNet will be created.
    
    Resource group should contain related networking resources:
    - VNet
    - Subnets
    - NSGs
    - Route tables
    - Public IPs
    
    Hub and spoke VNets are in separate resource groups for:
    - Clear separation of concerns
    - Independent lifecycle management
    - Granular RBAC control
    - Cost allocation and tracking
  EOT
  type    = string
  default = ""
}

variable cidr {
  description = <<-EOT
    List of CIDR address spaces for the VNet.
    
    Format: ["10.x.0.0/16"]
    
    CIDR Allocation Strategy:
    - Hub: 10.55.0.0/16 (65,536 addresses)
    - Dev Spoke: 10.56.0.0/16 (65,536 addresses)
    - UAT Spoke: 10.57.0.0/16 (65,536 addresses)
    - Common: 10.75.0.0/16 (65,536 addresses)
    
    Subnet Planning (/16 VNet breakdown):
    - /20 subnets: 16 subnets with 4,096 addresses each
    - /24 subnets: 256 subnets with 256 addresses each
    
    Reserved Addresses per Subnet:
    - Azure reserves 5 addresses in each subnet
    - .0: Network address
    - .1: Default gateway
    - .2, .3: Azure DNS
    - .255: Broadcast address
    
    Best Practices:
    - Plan for growth (don't use entire address space)
    - Use /20 or /24 for most subnets
    - Reserve space for future subnets
    - Document CIDR allocation strategy
    
    Why Multiple CIDRs:
    - Can specify multiple non-contiguous ranges
    - Useful for network expansion without renumbering
    - This infrastructure uses single CIDR per VNet
    
    Example:
    cidr = ["10.56.0.0/16"]
  EOT
  type = list
}

variable "tags" {
  description = <<-EOT
    Map of tags to apply to the VNet for organization and governance.
    
    Common tags:
    - Application: Application or service name
    - Owner: Team or individual responsible
    - Stack: hub, spoke, common
    - Environment: dev, uat, prod
    - ManagedBy: terraform, manual
    - CostCenter: For cost allocation
    
    Benefits:
    - Cost tracking and allocation
    - Resource organization and filtering
    - Compliance and governance
    - Automation and lifecycle management
    
    Tags are inherited by some child resources (not all)
    Subnets, NSGs, and route tables need explicit tagging
    
    Example:
    tags = {
      Application = "jcapp"
      Owner       = "enfin"
      Stack       = "hub"
      Environment = "production"
    }
  EOT
  type        = map(string)
  default     = {}
}