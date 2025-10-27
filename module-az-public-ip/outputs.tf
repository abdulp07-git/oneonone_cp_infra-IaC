# ==========================================
# Public IP Address Outputs
# ==========================================
# These outputs provide the resource ID and IP address for
# associating with resources and configuring DNS

# ==========================================
# Public IP Resource ID
# ==========================================
output "id" {
  description = <<-EOT
    Azure resource ID of the public IP address.
    
    Format: /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/publicIPAddresses/{name}
    
    Used by:
    - Application Gateway: Frontend IP configuration
    - Azure Firewall: IP configuration
    - VPN Gateway: Gateway IP configuration
    - Bastion: IP configuration
    - Load Balancer: Frontend IP configuration
    
    Usage Examples:
    
    1. Application Gateway:
       module "app_gateway" {
         appgw_publicip = module.hub_appgw_public_ip.id
         ...
       }
    
    2. Azure Firewall:
       module "firewall" {
         publicip = module.hub_fw_public_ip.id
         ...
       }
    
    3. VPN Gateway:
       module "vpn_gateway" {
         vpn_gwy_pip = module.vpn_gwy_pip.id
         ...
       }
    
    4. Azure Bastion:
       module "bastion" {
         publicip = module.hub_bastion_public_ip.id
         ...
       }
    
    Association:
    - Public IP must exist before resource creation
    - Resource references public IP by resource ID
    - Cannot change public IP after resource creation
    - Delete resource before deleting public IP
    
    The resource ID is required by Azure to link the public IP
    to the resource's network configuration.
  EOT
  value       = azurerm_public_ip.publicip.id
}

# ==========================================
# Public IP Address
# ==========================================
output "ip" {
  description = <<-EOT
    The actual public IP address (IPv4).
    
    Format: "x.x.x.x" (e.g., "20.192.1.5")
    
    Used for:
    - DNS A record configuration
    - External service whitelisting
    - On-premises VPN gateway configuration
    - Route table exception rules
    - Documentation and runbooks
    
    Usage Examples:
    
    1. DNS Configuration:
       # Create DNS A record
       A record: *.enftbazudev.jaspercolin.com → 20.192.1.5
       
       # Verify DNS resolution
       nslookup api.enftbazudev.jaspercolin.com
       # Should return: 20.192.1.5
    
    2. External Service Whitelisting:
       # Provide to external API providers
       "Please whitelist IP: 20.192.1.5"
       # For AKS egress through firewall
    
    3. On-Premises VPN Configuration:
       # Cisco/Fortinet/Palo Alto firewall
       remote-gateway-address: 20.192.1.5
       tunnel-endpoint: 20.192.1.5
    
    4. Route Table (UDR):
       module "route_table" {
         fwpublicip = "{module.hub_fw_public_ip.ip}/32"
         ...
       }
       # Prevents firewall routing loop
    
    5. Monitoring and Alerts:
       # Track inbound connections from internet
       # Alert on suspicious traffic to this IP
       # DDoS protection monitoring
    
    IP Assignment Timing:
    - Static allocation: IP assigned immediately when created
    - IP visible in outputs after terraform apply
    - IP persists until public IP resource is deleted
    - IP address never changes (static allocation)
    
    IP Address Characteristics:
    - IPv4 only (IPv6 separate resource)
    - Globally routable internet address
    - Unique within Azure region
    - May be recycled if deleted (not guaranteed to get same IP)
    
    Finding IP Address:
    1. Terraform output: terraform output
    2. Azure Portal: Public IP resource → Overview
    3. Azure CLI: az network public-ip show --name <n> --query ipAddress
    4. PowerShell: Get-AzPublicIpAddress -Name <n>
    
    IP Address Changes:
    - Static IP: Never changes (unless resource deleted)
    - Dynamic IP: Changes when resource stopped/started
    - To get new static IP: Delete and recreate public IP
    - DNS TTL consideration: Wait for TTL expiry after IP change
    
    Security Considerations:
    - This IP is public (internet routable)
    - Protect with NSG, WAF, or firewall rules
    - Monitor for malicious traffic
    - Enable DDoS protection for critical IPs
    - Don't expose unnecessary ports
    
    Documentation:
    - Document which resource uses which IP
    - Maintain IP inventory
    - Track IP assignments in runbooks
    - Include in disaster recovery plans
    
    Common Issues:
    - DNS not resolving: Check A record and TTL
    - Cannot connect: Check NSG and firewall rules
    - IP changed: Verify static allocation
    - IP null: Resource not fully created yet
  EOT
  value       = azurerm_public_ip.publicip.ip_address
}