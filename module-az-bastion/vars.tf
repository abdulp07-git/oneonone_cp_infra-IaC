# ==========================================
# Azure Bastion Host Configuration Variables
# ==========================================
# This module creates an Azure Bastion host for secure remote access
# to virtual machines without exposing them to the public internet.
#
# Architecture Role:
# Azure Bastion provides secure RDP/SSH connectivity to VMs:
#
# Administrator → Azure Portal (HTTPS) → Bastion Host → 
# Private VM (no public IP) → RDP/SSH session
#
# Security Benefits:
# - No public IPs on VMs (attack surface reduction)
# - No need to manage NSG rules for RDP/SSH
# - No need for jump boxes or VPN
# - All traffic over SSL (port 443)
# - Integrated with Azure RBAC
# - Session recording and audit logs
# - Protection against port scanning and DDoS
#
# Bastion Features by SKU:
# Basic SKU:
# - RDP and SSH connectivity
# - Connect via Azure Portal
# - Up to 25 concurrent sessions
# - Suitable for dev/test environments
#
# Standard SKU:
# - All Basic features
# - File transfer (upload/download)
# - Copy/paste functionality
# - Native client support (SSH/RDP directly)
# - Tunneling feature for CLI access
# - Up to 50 concurrent sessions
# - IP-based connection (connect to IP directly)
# - Shareable links
# - Session recording
# - Suitable for production environments
#
# Network Requirements:
# - Dedicated subnet named "AzureBastionSubnet" (exact name required)
# - Minimum /27 (32 IPs) subnet size
# - Standard public IP (static allocation)
# - No NSG or UDR on bastion subnet (or properly configured)
#
# This Infrastructure Usage:
# - Bastion in hub VNet (centralized access)
# - Connects to management VMs across all environments
# - Access to AKS cluster via bastion VM
# - No direct internet access to VMs
# - All management operations through Bastion
# ==========================================

variable "name" {
  description = <<-EOT
    Base name for the Azure Bastion host.
    
    This name is used to create the bastion resource identifier.
    Automatically appends "-host" suffix to create full name.
    
    Naming convention: <company>-<env>-bastion
    Example input: "jc-dev-bastion"
    Actual resource: "jc-dev-bastion-host"
    
    The bastion host becomes accessible through Azure Portal:
    1. Navigate to target VM
    2. Click "Connect" → "Bastion"
    3. Enter credentials
    4. Secure session established
    
    Name considerations:
    - Should indicate environment (dev/prod)
    - Unique within resource group
    - Used in monitoring and diagnostics
    - Appears in Azure Portal navigation
  EOT
  type    = string
  default = ""
}

variable "location" {
  description = <<-EOT
    Azure region for Bastion host deployment.
    
    Must match the VNet location where Bastion will be deployed.
    Bastion cannot be deployed in a different region than its VNet.
    
    Typically matches hub resource group location.
    
    Example: "centralindia"
    
    Region considerations:
    - Must support Bastion service (most regions do)
    - Latency to VMs (same region = lower latency)
    - Compliance and data residency requirements
    - Cost variations per region
    
    Connection performance:
    - User → Bastion: Depends on user's location to Azure region
    - Bastion → VM: Low latency (same region)
  EOT
  type    = string
  default = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group name where Bastion will be deployed.
    
    Typically the hub resource group for centralized management.
    Bastion in hub can access VMs in peered spoke VNets.
    
    Example: "jc-default-hub-rg"
    
    Bastion deployment strategy:
    - Single Bastion in hub VNet (this approach)
      Pros: Cost-effective, centralized management
      Cons: Single point of access
    
    - Multiple Bastions per environment
      Pros: Isolated access, better performance scaling
      Cons: Higher cost, more management overhead
    
    In this infrastructure:
    - One Bastion in hub
    - Access to VMs across all peered VNets (hub and spokes)
    - Centralized access control and auditing
  EOT
  type    = string
  default = ""
}

variable "sku" {
  description = <<-EOT
    Azure Bastion SKU tier.
    
    Available SKUs:
    - Basic: Essential connectivity, portal access only
    - Standard: Advanced features, native client support
    
    SKU Comparison:
    
    Basic ($140/month):
    - Portal-based RDP/SSH
    - 25 concurrent sessions
    - Copy/paste enabled
    - No file transfer
    - No native client support
    
    Standard ($280/month):
    - All Basic features
    - File transfer (upload/download)
    - 50 concurrent sessions
    - Native client support (az network bastion tunnel)
    - IP-based connection
    - Shareable links
    - Session recording
    
    Choosing SKU:
    - Basic: Dev/test, small teams, cost-sensitive
    - Standard: Production, larger teams, file transfer needs
    
    SKU can be upgraded without recreating Bastion.
    Upgrade: Basic → Standard (supported)
    Downgrade: Standard → Basic (requires recreation)
    
    Example: "Standard" for production environments
  EOT
  type    = string
  default = ""
}

variable "bastion_subnetid" {
  description = <<-EOT
    Subnet ID for Azure Bastion deployment.
    
    CRITICAL REQUIREMENTS:
    1. Subnet must be named EXACTLY "AzureBastionSubnet" (Azure requirement)
    2. Minimum size: /27 (32 IP addresses)
    3. Recommended size: /26 (64 IPs) or /24 (256 IPs) for growth
    4. Must be in the same VNet as target VMs or peered VNets
    5. Cannot contain other resources (Bastion-only subnet)
    
    Subnet sizing guidance:
    - /27 (32 IPs): ~25 concurrent sessions (minimum)
    - /26 (64 IPs): ~50 concurrent sessions (recommended)
    - /24 (256 IPs): Large organizations, multiple environments
    
    Azure reserves 5 IPs per subnet for internal use.
    Effective IPs = Total - 5
    
    NSG considerations:
    - Bastion subnet can have NSG attached
    - Must allow required Bastion traffic:
      Inbound: 443 from Internet (GatewayManager)
      Outbound: 443, 3389, 22 to VNet (to target VMs)
    - Azure provides default Bastion NSG rules
    
    UDR considerations:
    - Default: No UDR on Bastion subnet (recommended)
    - If UDR needed: Must not break Bastion connectivity
    - Next hop to Internet must be "Internet" (not firewall)
    
    Taken from subnet module output.
    
    Example: module.hub_subnet.subnet_out["AzureBastionSubnet"].id
  EOT
  type    = string
  default = ""
}

variable "publicip" {
  description = <<-EOT
    Public IP address resource ID for Bastion frontend.
    
    REQUIREMENTS:
    - SKU: Standard (Basic not supported)
    - Allocation: Static (Dynamic not supported)
    - Should be zone-redundant if region supports zones
    - Used exclusively by Bastion (cannot be shared)
    
    The public IP:
    - Frontend for all Bastion connections
    - Used for outbound connectivity to target VMs
    - Source IP for connections to VMs
    - Billed separately from Bastion host
    
    IP Properties:
    - Static allocation ensures IP doesn't change
    - DNS label optional (rarely needed for Bastion)
    - Standard SKU required for zone redundancy
    
    Connection flow:
    User browser (HTTPS) → Public IP (443) → 
    Bastion Host → VM Private IP (RDP 3389 / SSH 22)
    
    Security notes:
    - Only port 443 open to internet
    - Traffic encrypted end-to-end
    - No direct RDP/SSH to VMs from internet
    - NSG rules protect backend communication
    
    Taken from public IP module output.
    
    Example: module.hub_bastion_public_ip.id
    
    Cost consideration:
    - Static Standard public IP: ~$4/month
    - Reserved even if Bastion is stopped
    - Additional cost to Bastion service fee
  EOT
  type    = string
  default = ""
}

variable "tags" {
  description = <<-EOT
    Resource tags for Azure Bastion host.
    
    Standard tags for tracking and management:
    - Application: "jcapp"
    - Owner: "enfin"
    - Environment: "hub" (shared across environments)
    - Stack: "hub"
    - ManagedBy: "terraform"
    - CostCenter: For chargeback
    - Purpose: "secure-vm-access"
    
    Tags are used for:
    - Cost allocation and reporting
    - Resource organization in Portal
    - Policy enforcement
    - Automation and governance
    - Access control via tag-based policies
    
    Bastion costs:
    - Bastion host: ~$140-280/month (SKU dependent)
    - Public IP: ~$4/month
    - Outbound data transfer charges
    
    Tags help track these costs across departments/projects.
  EOT
  type        = map(string)
  default     = {}
}