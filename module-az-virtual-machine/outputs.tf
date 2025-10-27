
# ==========================================
# Virtual Machine Outputs
# ==========================================
# These outputs provide essential VM information for RBAC assignments
# and SSH key distribution

# ==========================================
# VM Managed Identity Principal ID
# ==========================================
output "principal_id" {
  description = <<-EOT
    Principal ID of the VM's system-assigned managed identity.
    
    Used by:
    - RBAC modules: Grant roles to VM for Azure resource access
    - ACR access: AcrPush role for build agent VMs
    - AKS access: Cluster Admin role for bastion VMs
    - Key Vault access: Secrets User role for application VMs
    
    Common Role Assignments:
    1. Bastion VM:
       - Azure Kubernetes Service Cluster Admin Role (AKS)
       - Allows kubectl access to manage clusters
    
    2. Build Agent VM (VMSS):
       - AcrPush (Container Registry)
       - Azure Kubernetes Service Cluster Admin Role (AKS)
       - Allows image push and deployment
    
    3. Application VMs (RabbitMQ, MongoDB):
       - Storage Blob Data Contributor (if needed)
       - Key Vault Secrets User (for configuration)
    
    The identity is automatically created when VM is deployed
    and removed when VM is deleted.
    
    Format: GUID (e.g., "12345678-1234-1234-1234-123456789012")
  EOT
  value = azurerm_linux_virtual_machine.vm.identity[0].principal_id
}


# ==========================================
# SSH Private Key File
# ==========================================
# Saves the auto-generated private key to local file system
#
# Security Considerations:
# - File created in temp directory (ephemeral)
# - File permissions: 0600 (owner read/write only)
# - Should be published as secure pipeline artifact
# - Never commit to version control
# - Store in secure location (Azure Key Vault, password manager)
#
# File Usage:
# 1. Download from pipeline artifacts
# 2. Save to ~/.ssh/ directory
# 3. Set permissions: chmod 600 <vm-name>.pem
# 4. Connect: ssh -i ~/.ssh/<vm-name>.pem <username>@<vm-ip>
#
# Connection Examples:
# - Bastion VM: ssh -i bastion-vm.pem adminuser@10.55.16.5
# - SonarQube VM: ssh -i sonarcube-vm.pem adminuser@<public-ip>
# - RabbitMQ VM: ssh -i rabbitmq-vm.pem adminuser@10.56.48.5
#
# Access Patterns:
# 1. VMs with Public IP:
#    - Direct SSH from internet (if NSG allows)
#    - ssh -i <key> <user>@<public-ip>
#
# 2. VMs with Private IP only:
#    - Access via Azure Bastion (browser-based)
#    - Access via Bastion VM (jump box)
#    - Access via VPN/ExpressRoute
#
# Key Rotation:
# - Regenerate VM to get new key pair
# - Or manually add additional SSH keys to ~/.ssh/authorized_keys

resource "local_file" "private_key_pem" { 
    content         = tls_private_key.rsa-key.private_key_pem 
    filename        = "${var.temp_dir}/${var.name}.pem" 
    file_permission = "0600" 
    depends_on = [ tls_private_key.rsa-key ]
}

output "private_ip_address" {
  description = "Private IP address of the virtual machine"
  value       = azurerm_linux_virtual_machine.vm.private_ip_address
}