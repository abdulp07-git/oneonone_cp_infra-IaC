# ==========================================
# Site-to-Site VPN Connection Variables
# ==========================================
# This module creates the VPN connection that establishes an IPsec
# tunnel between Azure Virtual Network Gateway and on-premises network.
#
# Site-to-Site VPN Architecture:
# ┌─────────────────────────────────────────────────────────────┐
# │ Azure Hub VNet (10.55.0.0/16)                              │
# │                                                             │
# │ ┌─────────────────────────────────────────────────────────┐ │
# │ │ Virtual Network Gateway                                 │ │
# │ │ - Azure VPN endpoint                                    │ │
# │ │ - Public IP: 20.x.x.x                                   │ │
# │ │ - Deployed in GatewaySubnet                             │ │
# │ └─────────────────────────────────────────────────────────┘ │
# │                              ▲                              │
# │                              │                              │
# └──────────────────────────────┼──────────────────────────────┘
#                                │
#                                │ IPsec Tunnel (THIS MODULE)
#                                │ - Encrypted connection
#                                │ - IKEv2 protocol
#                                │ - Pre-shared key authentication
#                                │
# ┌──────────────────────────────┼──────────────────────────────┐
# │                              │                              │
# │                              ▼                              │
# │ ┌─────────────────────────────────────────────────────────┐ │
# │ │ On-Premises VPN Device                                  │ │
# │ │ - Public IP: 203.115.106.82                             │ │
# │ │ - Represented by Local Network Gateway in Azure        │ │
# │ │ - Routes to on-prem networks (192.168.x.0/24)          │ │
# │ └─────────────────────────────────────────────────────────┘ │
# │                                                             │
# │ On-Premises Network (192.168.0.0/16)                       │
# └─────────────────────────────────────────────────────────────┘
#
# VPN Connection Components:
# Three resources work together to create the VPN:
#
# 1. Virtual Network Gateway (created separately):
#    - Azure side of the tunnel
#    - Has public IP for receiving connections
#    - Handles encryption/decryption
#    - Deployed in GatewaySubnet
#
# 2. Local Network Gateway (created separately):
#    - Logical representation of on-premises side
#    - Stores on-prem public IP and network CIDRs
#    - No actual VPN functionality
#
# 3. VPN Connection (THIS MODULE):
#    - Links the two gateways together
#    - Configures IPsec/IKE parameters
#    - Stores pre-shared key for authentication
#    - Establishes the encrypted tunnel
#
# What This Module Does:
# - Creates the connection resource linking both gateways
# - Configures IPsec settings (IKEv2, authentication)
# - Enables encrypted communication between Azure and on-premises
# - Automatically initiates tunnel establishment
#
# Prerequisites:
# Before creating this connection:
# ✓ Virtual Network Gateway must be created and active
# ✓ Local Network Gateway must be created
# ✓ On-premises VPN device must be configured
# ✓ Pre-shared key must be agreed upon with network team
# ✓ On-premises firewall must allow IPsec traffic (UDP 500, 4500, ESP)
#
# After Connection Creation:
# 1. Azure initiates connection to on-premises public IP
# 2. IKE negotiation begins (Phase 1)
# 3. Pre-shared key validates both sides
# 4. IPsec SA established (Phase 2)
# 5. Tunnel shows "Connected" status
# 6. Traffic can flow between Azure and on-premises
#
# Traffic Flow Example:
# Azure VM (10.56.16.10) → On-Premises Server (192.168.40.50)
# 1. VM sends packet to 192.168.40.50
# 2. Azure routing sees destination in Local Network Gateway CIDRs
# 3. Packet routed to Virtual Network Gateway
# 4. VPN Gateway encrypts packet with IPsec
# 5. Encrypted packet sent through tunnel to on-premises
# 6. On-prem VPN device decrypts packet
# 7. On-prem routing forwards to 192.168.40.50
# 8. Return traffic follows same path in reverse
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the VPN connection resource.
    
    This is the logical connection that links the Virtual Network Gateway
    to the Local Network Gateway, establishing the IPsec tunnel.
    
    Naming Convention:
    - Include "s2s" (site-to-site) for clarity
    - Include environment: jc-{env}-s2s
    - Descriptive: jc-default-hub-s2s-vpn
    
    Examples:
    - "jc-default-hub-s2s" for default hub environment
    - "jc-prod-s2s-vpn" for production
    - "jc-hub-onprem-connection" alternative naming
    
    This name appears in:
    - Azure Portal (Virtual Network Gateway → Connections)
    - Connection status monitoring
    - Azure Monitor alerts and logs
    - Network Watcher connection diagnostics
    
    Best Practice:
    - Keep name short but descriptive
    - Include direction if multiple connections (e.g., "s2s-primary", "s2s-backup")
    - Avoid generic names like "vpn" or "connection"
    - Use consistent naming across related resources
  EOT
  type        = string
  default     = ""
}

variable "location" {
  description = <<-EOT
    Azure region where the VPN connection metadata is stored.
    
    Important: Must match the Virtual Network Gateway's region.
    The connection resource location must be the same as the gateway.
    
    Typical Value: Same as hub VNet region (e.g., "centralindia")
    
    Why This Matters:
    - Connection is tied to the Virtual Network Gateway
    - Gateway exists in specific region
    - Connection metadata stored in same region for consistency
    - Affects where connection logs are stored
    
    Note: IPsec tunnel itself is not tied to a specific region
    The tunnel connects Azure (any region) to on-premises (anywhere)
    
    Example: "centralindia"
  EOT
  type        = string
  default     = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group where the VPN connection will be created.
    
    Best Practice: Use the hub resource group
    - Same resource group as Virtual Network Gateway
    - Same resource group as Local Network Gateway
    - Centralizes all VPN components for easier management
    
    Why Hub Resource Group:
    - VPN is hub infrastructure component
    - Spokes access on-premises via hub gateway transit
    - Easier to manage all networking resources together
    - Consistent with hub-spoke design pattern
    
    Example: "jc-default-hub-rg"
    
    Access Control:
    - Resource group RBAC controls who can manage connection
    - Separate network team access from application teams
    - Use Network Contributor role for connection management
  EOT
  type        = string
  default     = ""
}

variable "vpn-gwy" {
  description = <<-EOT
    Resource ID of the Azure Virtual Network Gateway (VPN Gateway).
    
    This is the Azure side of the VPN tunnel - the gateway that
    terminates the IPsec connection from on-premises.
    
    Format:
    /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/virtualNetworkGateways/{name}
    
    Example:
    /subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-default-hub-rg/providers/Microsoft.Network/virtualNetworkGateways/jc-default-hub-vnetgwy
    
    Source: Taken from Virtual Network Gateway module output
    ```hcl
    module "s2s_connection" {
      source  = "../module-az-s2s"
      vpn-gwy = module.virtual_network_gwy.id  # From VPN gateway module
      # ... other variables
    }
    ```
    
    Virtual Network Gateway Properties:
    - Deployed in GatewaySubnet (dedicated subnet)
    - Has public IP for receiving VPN connections
    - Handles IPsec encryption/decryption
    - Routes traffic between Azure and on-premises
    - SKU determines bandwidth and features (VpnGw1, VpnGw2, etc.)
    
    Gateway Must Be Active:
    - Gateway takes 30-45 minutes to deploy
    - Must be in "Succeeded" provisioning state
    - Connection will fail if gateway not fully deployed
    
    Verification:
    ```bash
    # Check gateway status
    az network vnet-gateway show \
      --ids {vpn-gwy} \
      --query "{Name:name, State:provisioningState, IP:ipConfigurations[0].publicIpAddress.id}"
    
    # Should show:
    # Name: jc-default-hub-vnetgwy
    # State: Succeeded
    # IP: {public-ip-resource-id}
    ```
    
    Common Issues:
    - Gateway not deployed: Wait for gateway creation to complete
    - Wrong gateway ID: Verify resource ID format is correct
    - Gateway deleted: Cannot create connection without gateway
    - Gateway in wrong region: Connection must be in same region
  EOT
  type        = string
  default     = ""
}

variable "local-gwy" {
  description = <<-EOT
    Resource ID of the Local Network Gateway.
    
    This represents the on-premises side of the VPN tunnel.
    It contains the on-premises public IP and network CIDRs.
    
    Format:
    /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/localNetworkGateways/{name}
    
    Example:
    /subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-default-hub-rg/providers/Microsoft.Network/localNetworkGateways/jc-default-hub-localnetgwy
    
    Source: Taken from Local Network Gateway module output
    ```hcl
    module "s2s_connection" {
      source    = "../module-az-s2s"
      local-gwy = module.local_network_gwy.id  # From local gateway module
      # ... other variables
    }
    ```
    
    Local Network Gateway Properties:
    - Stores on-premises VPN device public IP (gateway_address)
    - Lists on-premises network CIDRs (address_space)
    - No actual VPN functionality (logical resource only)
    - Azure uses this info to route and establish tunnel
    
    What This Defines:
    1. Where to connect: On-premises public IP (203.115.106.82)
    2. What to route: On-premises networks (192.168.40.0/24, etc.)
    3. How to identify: Remote peer for IPsec negotiation
    
    Verification:
    ```bash
    # Check local gateway configuration
    az network local-gateway show \
      --ids {local-gwy} \
      --query "{Name:name, RemoteIP:gatewayIpAddress, Networks:localNetworkAddressSpace.addressPrefixes}"
    
    # Should show:
    # Name: jc-default-hub-localnetgwy
    # RemoteIP: 203.115.106.82
    # Networks: ["192.168.40.0/24", "192.168.43.0/24", "192.168.30.0/24"]
    ```
    
    Important:
    - Local gateway must exist before creating connection
    - On-prem IP and CIDRs must be correct
    - CIDR overlap with Azure VNets will cause routing issues
    - Can update gateway without recreating connection
    
    Multiple Connections:
    - Can have multiple connections to same local gateway
    - Useful for active-active configurations
    - Each connection can have different settings
  EOT
  type        = string
  default     = ""
}

variable "shared-key" {
  description = <<-EOT
    Pre-shared key (PSK) for IPsec authentication.
    
    This is the password that authenticates the VPN tunnel.
    Both Azure and on-premises VPN device must use the SAME key.
    
    Security Requirements:
    - Minimum 8 characters (recommend 32+)
    - Complex: Mix of uppercase, lowercase, numbers, special characters
    - Random: Use password generator, not dictionary words
    - Secret: Store in Azure Key Vault, never in code or logs
    
    Character Restrictions:
    - Allowed: A-Z, a-z, 0-9, and special characters
    - Length: 1-128 characters
    - No spaces allowed
    - Case-sensitive
    
    Example Strong Key:
    "xK9#mP2$vL7@nQ5!wR8^tY4&uI3*oP1%eW6"
    
    ⚠️ CRITICAL SECURITY NOTES:
    - This key is like a password for your VPN
    - Anyone with this key can impersonate your network
    - Rotate regularly (e.g., annually or when personnel changes)
    - Never commit to version control
    - Never log or display in plain text
    - Limit access to minimal personnel
    
    Key Management in This Infrastructure:
    ```hcl
    # Read from Azure Key Vault (secure method)
    module "shared-key" {
      source      = "../module-keyvault-data"
      secret_name = "jc-s2s-vpn-psk"
      keyvault_id = "/subscriptions/.../vaults/jc-infra-secrets-kv"
    }
    
    module "s2s" {
      source     = "../module-az-s2s"
      shared-key = module.shared-key.value  # Retrieved from Key Vault
      # ... other variables
    }
    ```
    
    Key Vault Setup:
    ```bash
    # Generate strong random key
    SHARED_KEY=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-32)
    
    # Store in Key Vault
    az keyvault secret set \
      --vault-name jc-infra-secrets-kv \
      --name jc-s2s-vpn-psk \
      --value "$SHARED_KEY"
    
    # Securely share with on-prem team
    # Do NOT email or message in clear text
    # Use secure method: encrypted email, password vault, etc.
    ```
    
    Coordination with On-Premises:
    1. Generate key in Azure or on-premises (doesn't matter which)
    2. Securely communicate key to other side
    3. Configure on Azure: Store in Key Vault
    4. Configure on-premises: Set in VPN device configuration
    5. Both sides MUST match exactly (case-sensitive)
    
    Key Mismatch Symptoms:
    - VPN shows "Connecting" but never "Connected"
    - IKE Phase 1 fails
    - VPN device logs show authentication failure
    - Azure connection status: "Not Connected"
    
    Verification:
    ```bash
    # Test connection (don't show key)
    az network vpn-connection show \
      --resource-group jc-default-hub-rg \
      --name jc-default-hub-s2s \
      --query connectionStatus
    
    # Should show: "Connected"
    # If "Not Connected", verify shared key matches on both sides
    ```
    
    Key Rotation Process:
    1. Schedule maintenance window (brief VPN downtime)
    2. Generate new key
    3. Update on-premises VPN device first
    4. Update Azure connection (this variable)
    5. Run terraform apply
    6. Verify connection re-establishes
    7. Total downtime: 1-2 minutes
    
    Troubleshooting Key Issues:
    
    Connection Won't Establish:
    - Verify key matches exactly on both sides
    - Check for trailing spaces or line breaks
    - Confirm character encoding (UTF-8)
    - Try simpler key temporarily to isolate issue
    
    Key Compromised:
    - Rotate immediately
    - Generate new random key
    - Update both sides ASAP
    - Review VPN logs for unauthorized access
    - Document incident
    
    Access Control:
    - Limit who can view key in Key Vault
    - Use "Key Vault Secrets User" role (read-only)
    - Audit Key Vault access logs
    - Alert on key retrievals
    
    Compliance:
    - Document key rotation policy
    - Log rotation events
    - Maintain key version history in Key Vault
    - Review access quarterly
    
    Terraform State Security:
    ⚠️ The shared key is stored in Terraform state file
    - Encrypt state file (Azure Storage encryption enabled)
    - Restrict access to state file
    - Use separate state file per environment
    - Enable state file audit logging
    - Consider using Terraform Cloud for encrypted state
  EOT
  type        = string
  default     = ""
  sensitive   = true  # Prevents display in console output
}