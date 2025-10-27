# ==========================================
# Virtual Machine Configuration Variables
# ==========================================
# This module creates a Linux virtual machine with:
# - Auto-generated RSA SSH key pair (4096-bit)
# - System-assigned managed identity
# - Optional public IP address
# - Network interface in specified subnet
# - Custom VM image support
#
# Usage in Infrastructure:
# - Bastion VM: Management access to private resources
# - SonarQube VM: Code quality scanning
# - HashiCorp Vault VM: Application secrets management
# - RabbitMQ VM: Message queue + Redis cache
# - MongoDB VM: Document database
#
# Security Model:
# - SSH key authentication only (password auth disabled)
# - Private key automatically saved to temp directory
# - System-assigned identity for Azure resource access
# - Optional public IP for external access (disabled by default)
# - Network security controlled via NSG on subnet
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the virtual machine.
    
    Used for:
    - VM resource name
    - Network interface name: <n>-nic
    - Internal IP configuration: <n>-ip-internal
    - Public IP name: <n>-public-ip (if enabled)
    - SSH key file name: <n>.pem
    
    Examples:
    - "jc-dev-bastion-vm"
    - "jc-dev-rabbitmq-vm"
    - "jc-sonarcube-vm"
  EOT
  type    = string
  default = ""
}

variable "location" {
  description = "Azure region for VM deployment. Should match resource group location"
  type    = string
  default = ""
}

variable "resourcegroup" {
  description = "Resource group name where VM will be deployed"
  type    = string
  default = ""
}

variable "vm_subnetid" {
  description = <<-EOT
    Subnet ID where the VM network interface will be attached.
    
    Subnet considerations:
    - Should have NSG with appropriate security rules
    - Sufficient IP addresses for all VMs
    - Private subnet for internal VMs (Bastion, RabbitMQ, MongoDB)
    - Public subnet for externally accessible VMs (SonarQube, Vault)
    
    Network interface gets dynamic private IP from this subnet.
  EOT
  type    = string
  default = ""
}

variable "disk_type" {
  description = <<-EOT
    OS disk storage type.
    
    Options:
    - Standard_LRS: HDD, lowest cost, good for dev/test
    - StandardSSD_LRS: SSD, balanced performance and cost
    - Premium_LRS: Premium SSD, high IOPS, requires premium-capable VM size
    - UltraSSD_LRS: Ultra SSD, highest performance (requires specific VM sizes)
    
    Recommended:
    - Dev/Test: Standard_LRS (cost-effective)
    - Production: StandardSSD_LRS or Premium_LRS (better performance)
    - Database workloads: Premium_LRS or UltraSSD_LRS
  EOT
  type    = string
  default = ""
}

variable "vm_size" {
  description = <<-EOT
    Azure VM size (SKU) determining compute resources.
    
    Common Sizes:
    - Standard_B1s: 1 vCPU, 1 GiB RAM (minimal workloads)
    - Standard_B2s: 2 vCPUs, 4 GiB RAM (light workloads)
    - Standard_D2a_v4: 2 vCPUs, 8 GiB RAM (general purpose)
    - Standard_D4a_v4: 4 vCPUs, 16 GiB RAM (medium workloads)
    
    Considerations:
    - B-series: Burstable, cost-effective for variable workloads
    - D-series: General purpose, consistent performance
    - E-series: Memory-optimized for databases
    - F-series: Compute-optimized for CPU-intensive tasks
    
    Current deployments:
    - Bastion VM: Standard_D2a_v4
    - RabbitMQ/MongoDB: Standard_B2s
    - SonarQube: Standard_D2a_v4
  EOT
  type    = string
  default = ""
}

variable "tags" {
  description = "Map of tags for resource organization, cost tracking, and governance"
  type        = map(string)
  default     = {}
}

variable "vm-username" {
  description = <<-EOT
    Administrator username for SSH login.
    
    Requirements:
    - 1-64 characters
    - Cannot be reserved names (admin, administrator, root, etc.)
    - Alphanumeric and hyphen characters only
    
    Security:
    - SSH key authentication only (password disabled)
    - Username not sensitive (key provides security)
    
    Default: "adminuser"
    
    SSH Login:
    ssh -i <n>.pem <username>@<vm-private-ip>
  EOT
  type = string
  default = ""
}

variable "imageid" {
  description = <<-EOT
    Resource ID of the custom VM image to use.
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Compute/images/{name}
    
    Custom Image Benefits:
    - Pre-installed software and configurations
    - Faster deployment (no post-provisioning scripts)
    - Consistency across VMs
    - Reduced deployment time
    
    Common Infrastructure Image:
    - Location: jc-infra-common-rg
    - Name: jc-common-vm-image-20250710.5
    - Pre-installed: Azure CLI, Docker, monitoring agents
    
    All VMs in infrastructure use the same base image for consistency.
  EOT
  type = string
}

variable "temp_dir" {
  description = <<-EOT
    Directory path where SSH private key (.pem file) will be saved.
    
    Usage:
    - CI/CD pipelines: Artifact staging directory
    - Local development: Current working directory
    - Azure DevOps: $(Build.ArtifactStagingDirectory)
    
    Security:
    - File permissions: 0600 (owner read/write only)
    - Should be temporary/ephemeral storage
    - Not committed to version control
    - Published as pipeline artifact for secure access
    
    Key file name: <vm-name>.pem
    
    Example: If temp_dir = "/tmp" and name = "bastion-vm"
    Key saved to: /tmp/bastion-vm.pem
  EOT
  type = string
  default = ""
}

variable "enable_public_ip" {
  description = <<-EOT
    Enable public IP address for the VM.
    
    When enabled:
    - VM gets static public IP
    - Can be accessed from internet (if NSG allows)
    - Used for: SonarQube VM, Vault VM (external access needed)
    
    When disabled (default):
    - VM only has private IP
    - Accessible only from VNet or peered networks
    - Access via Bastion host for management
    - Used for: Bastion VM, RabbitMQ VM, MongoDB VM
    
    Security considerations:
    - Public IP increases attack surface
    - Requires strict NSG rules
    - Enable only when necessary
    - Consider Application Gateway or Load Balancer instead
    
    Default: false (private access only)
  EOT
  type        = bool
  default     = false
}

variable "public_ip_allocation_method" {
  description = <<-EOT
    Public IP allocation method (if public IP enabled).
    
    Options:
    - Static: IP address remains constant (recommended)
    - Dynamic: IP may change when VM is stopped/started
    
    Static benefits:
    - Consistent IP for DNS configuration
    - Firewall rules don't need updates
    - Better for production workloads
    
    Default: Static
  EOT
  type        = string
  default     = "Static"
}

variable "public_ip_sku" {
  description = <<-EOT
    Public IP SKU (if public IP enabled).
    
    Options:
    - Basic: Free, no SLA, no availability zone support
    - Standard: Paid, 99.99% SLA, zone-redundant
    
    Standard benefits:
    - Higher availability
    - Zone-redundant deployment
    - Secure by default (closed to inbound traffic)
    - Required for Standard Load Balancer
    
    Default: Standard (better availability)
  EOT
  type        = string
  default     = "Standard"
}