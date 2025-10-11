
# ==========================================
# Local Network Gateway Resource
# ==========================================
# Creates a Local Network Gateway that represents the on-premises
# VPN endpoint in Azure's site-to-site VPN configuration.
#
# What This Resource Does:
# - Defines on-premises public IP address for VPN connection
# - Lists on-premises network address spaces
# - Acts as logical representation of remote side in Azure
# - Enables Azure routing to on-premises networks
#
# Site-to-Site VPN Components:
# ┌──────────────────────────────────────────────────────┐
# │ Component 1: Virtual Network Gateway                 │
# │ - Located in Azure (GatewaySubnet)                   │
# │ - Azure's VPN endpoint                               │
# │ - Has public IP for inbound connections              │
# │ - Created in separate module                         │
# └──────────────────────────────────────────────────────┘
#                         │
#                         │ Linked by VPN Connection
#                         ▼
# ┌──────────────────────────────────────────────────────┐
# │ Component 2: Local Network Gateway (THIS MODULE)     │
# │ - Logical resource in Azure                          │
# │ - Represents on-premises endpoint                    │
# │ - Stores on-prem public IP and CIDRs                 │
# │ - No actual VPN functionality                        │
# └──────────────────────────────────────────────────────┘
#                         │
#                         │ Connected by VPN Connection
#                         ▼
# ┌──────────────────────────────────────────────────────┐
# │ Component 3: VPN Connection                          │
# │ - Links Virtual Network Gateway ↔ Local Network Gwy │
# │ - Configures IPsec parameters                        │
# │ - Stores pre-shared key                              │
# │ - Created in separate module                         │
# └──────────────────────────────────────────────────────┘
#
# Traffic Flow (Azure → On-Premises):
# 1. Azure VM sends packet to 192.168.40.10 (on-prem IP)
# 2. Azure routing sees destination in Local Network Gateway CIDRs
# 3. Packet routed to Virtual Network Gateway
# 4. VPN Gateway encrypts packet with IPsec
# 5. Sends to on-prem public IP (gateway_address)
# 6. On-prem VPN device decrypts and forwards
# 7. On-prem host receives packet
#
# Traffic Flow (On-Premises → Azure):
# 1. On-prem host sends to 10.56.0.10 (Azure spoke VM)
# 2. On-prem routing sends to VPN device
# 3. VPN device encrypts and sends to Azure VPN Gateway
# 4. Azure VPN Gateway decrypts
# 5. Azure routing forwards to spoke VNet via peering
# 6. Azure VM receives packet
#
# Why Called "Local" Network Gateway:
# - From Azure's perspective, it represents the "local" on-premises network
# - "Local" = remote/on-premises (confusing naming)
# - Think of it as "Local to on-premises" gateway definition
#
# Configuration Requirements:
# 1. On-Premises Side:
#    - VPN device with static public IP
#    - VPN device configured for IKEv2
#    - Same pre-shared key as Azure
#    - Routes to Azure VNet CIDRs
#    - Firewall allows IPsec (UDP 500, 4500, ESP)
#
# 2. Azure Side (this module):
#    - Correct on-prem public IP
#    - Complete list of on-prem CIDRs
#    - No CIDR overlap with Azure VNets
#
# 3. Connection (separate module):
#    - Links gateway resources
#    - Configures IPsec settings
#    - Stores pre-shared key
# ==========================================
resource "azurerm_local_network_gateway" "local-ngwy" {
  name = var.name
  location = var.location
  resource_group_name = var.resourcegroup

  # ==========================================
  # On-Premises Public IP Address
  # ==========================================
  # The internet-facing IP address of the on-premises VPN device
  # Azure initiates the VPN connection to this IP
  #
  # Must be:
  # - Static public IP (not dynamic)
  # - Reachable from internet
  # - VPN device listening on UDP 500/4500
  #
  # Example: "203.115.106.82"

  gateway_address = var.onprem-pip

  # ==========================================
  # On-Premises Network Address Spaces
  # ==========================================
  # List of on-premises network CIDRs that should be routable via VPN
  # Azure automatically creates routes for these destinations
  #
  # Critical Requirements:
  # - Must NOT overlap with any Azure VNet CIDRs
  # - Must include ALL on-prem networks needing access
  # - Can be updated later without VPN downtime
  #
  # Example:
  # ["192.168.40.0/24", "192.168.43.0/24", "192.168.30.0/24"]
  #
  # Azure Route Table Effect:
  # For each CIDR in this list, Azure creates route:
  # - Destination: 192.168.40.0/24
  # - Next Hop: Virtual Network Gateway
  # - Status: Active when VPN connected
  address_space = var.onprem-cidr
}


# ==========================================
# Post-Creation Configuration Steps
# ==========================================
# After creating the Local Network Gateway:
#
# 1. Create VPN Connection:
#    - Link this Local Network Gateway to Virtual Network Gateway
#    - Configure pre-shared key (must match on-premises)
#    - Set IKE version (IKEv2 recommended)
#    - Configure IPsec policies if needed
#
# 2. Configure On-Premises VPN Device:
#    - Set remote IP to Azure VPN Gateway public IP
#    - Configure pre-shared key (same as Azure)
#    - Enable IKEv2 protocol
#    - Add routes to Azure VNet CIDRs (10.55.0.0/16, 10.56.0.0/16, etc.)
#
# 3. Verify Connectivity:
#    ```bash
#    # Check VPN connection status in Azure
#    az network vpn-connection show \
#      --name jc-default-hub-s2s \
#      --resource-group jc-default-hub-rg \
#      --query connectionStatus
#    
#    # Should show: "Connected"
#    
#    # Test ping from Azure to on-prem
#    ping 192.168.40.10
#    
#    # Test ping from on-prem to Azure
#    ping 10.56.16.10
#    ```
#
# 4. Configure Spoke Access:
#    - Hub-to-spoke peering: allow_gateway_transit = true
#    - Spoke-to-hub peering: use_remote_gateways = true
#    - Spoke VMs can now reach on-premises via hub gateway
# ==========================================

# ==========================================
# Troubleshooting Common Issues
# ==========================================
# VPN Not Connecting:
# 1. Check on-prem public IP is correct:
#    - Verify gateway_address matches VPN device WAN IP
#    - Test reachability: ping or telnet to ports 500/4500
#
# 2. Verify pre-shared key matches:
#    - Azure connection and on-prem device must use same key
#    - Check for typos or encoding issues
#
# 3. Check on-prem firewall:
#    - Allow inbound UDP 500 (IKE)
#    - Allow inbound UDP 4500 (NAT-T)
#    - Allow inbound ESP (IP protocol 50)
#
# 4. Verify IKE version compatibility:
#    - Azure supports IKEv1 and IKEv2
#    - IKEv2 recommended for better security
#    - Check on-prem device supports chosen version
#
# Cannot Reach On-Premises Host:
# 1. VPN tunnel must be connected:
#    - Check connection status in Azure portal
#    - Look for "Connected" status
#
# 2. Verify on-prem CIDR is listed:
#    - Check address_space includes target network
#    - Update if needed: terraform apply
#
# 3. Check Azure routing:
#    ```bash
#    # View effective routes on Azure VM NIC
#    az network nic show-effective-route-table \
#      --ids /subscriptions/.../networkInterfaces/vm-nic
#    
#    # Look for route to on-prem CIDR via VirtualNetworkGateway
#    ```
#
# 4. Check on-prem return routing:
#    - On-prem must have routes to Azure CIDRs
#    - Routes should point to VPN device
#    - Verify with traceroute from on-prem host
#
# Cannot Reach Azure from On-Premises:
# 1. Check on-prem VPN device routes:
#    - Must have routes to all Azure VNet CIDRs
#    - Hub: 10.55.0.0/16
#    - Spokes: 10.56.0.0/16, 10.57.0.0/16, etc.
#
# 2. Check Azure NSG rules:
#    - Ensure NSGs allow traffic from on-prem CIDRs
#    - Check both inbound and outbound rules
#
# 3. Check Azure Firewall rules (if using):
#    - Allow on-prem CIDRs in network rules
#    - Check firewall logs for dropped packets
#
# Intermittent Connectivity:
# 1. Check for IP conflicts:
#    - Ensure no CIDR overlap between Azure and on-prem
#    - Verify no duplicate IPs in use
#
# 2. Monitor VPN tunnel health:
#    - Check for frequent reconnections
#    - Review VPN device logs
#    - Verify no ISP issues or packet loss
#
# 3. Check MTU settings:
#    - VPN adds overhead, may need to lower MTU
#    - Try MTU 1400 on Azure VMs
#    - Configure on VPN devices: 1400 bytes
# ==========================================

# ==========================================
# Maintenance and Updates
# ==========================================
# Updating On-Premises Public IP:
# 1. Update var.onprem-pip with new IP
# 2. Run: terraform apply
# 3. VPN tunnel reconnects automatically
# 4. Brief downtime (30-60 seconds) during update
#
# Adding New On-Premises Networks:
# 1. Update var.onprem-cidr with new CIDRs
# 2. Run: terraform apply
# 3. Azure routes updated automatically
# 4. No VPN tunnel disruption
# 5. Verify new routes: az network nic show-effective-route-table
#
# Monitoring:
# - Enable diagnostic logs on VPN connection
# - Monitor connection status (Connected/Disconnected)
# - Track data transfer metrics
# - Alert on connection status changes
# - Review VPN device logs regularly
#
# High Availability:
# For production, consider:
# - Active-active configuration (two VPN gateways)
# - Redundant on-prem VPN devices
# - Separate ISP connections
# - Automated failover configuration
# ==========================================