# ==========================================
# Site-to-Site VPN Connection
# ==========================================
# This module creates the IPsec VPN connection between Azure Virtual
# Network Gateway and the on-premises network represented by the
# Local Network Gateway.
#
# VPN Connection Purpose:
# Establishes an encrypted tunnel for secure communication between:
# - Azure VNets (hub and spokes via peering)
# - On-premises datacenter networks
#
# Connection Sequence:
# ┌────────────────────────────────────────────────────────────┐
# │ Step 1: Prerequisites (before this module)                │
# │ ✓ Virtual Network Gateway created (30-45 min deployment)  │
# │ ✓ Local Network Gateway created (instant)                 │
# │ ✓ On-premises VPN device configured and ready             │
# │ ✓ Pre-shared key agreed upon with network team            │
# │ ✓ Firewalls allow IPsec (UDP 500, 4500, ESP)             │
# └────────────────────────────────────────────────────────────┘
#                          ▼
# ┌────────────────────────────────────────────────────────────┐
# │ Step 2: Connection Creation (this module)                 │
# │ - Link Virtual Network Gateway to Local Network Gateway   │
# │ - Configure IPsec/IKE parameters                          │
# │ - Set pre-shared key                                      │
# │ - Set connection type (IPsec)                             │
# └────────────────────────────────────────────────────────────┘
#                          ▼
# ┌────────────────────────────────────────────────────────────┐
# │ Step 3: Tunnel Establishment (automatic)                  │
# │ 1. Azure initiates connection to on-prem public IP        │
# │ 2. IKE Phase 1: Authenticate using pre-shared key         │
# │ 3. IKE Phase 2: Establish IPsec Security Association      │
# │ 4. Tunnel status changes to "Connected"                   │
# │ 5. Routes automatically added for on-prem CIDRs           │
# └────────────────────────────────────────────────────────────┘
#                          ▼
# ┌────────────────────────────────────────────────────────────┐
# │ Step 4: Traffic Flow (after connection)                   │
# │ Azure VM → UDR → VPN Gateway → Encrypted Tunnel →         │
# │ On-Prem VPN Device → On-Prem Network                      │
# └────────────────────────────────────────────────────────────┘
#
# IPsec Tunnel Details:
#
# Phase 1 - IKE (Internet Key Exchange):
# - Authenticates both sides using pre-shared key
# - Negotiates encryption algorithms
# - Establishes secure channel for Phase 2
# - Protocol: IKEv2 (configured in this module)
#
# Phase 2 - IPsec:
# - Negotiates IPsec Security Association (SA)
# - Defines encryption for data packets
# - Establishes the actual data tunnel
# - Traffic encrypted with AES-256 by default
#
# Encryption:
# - Default: AES-256-GCM for data encryption
# - SHA-256 for integrity
# - DH Group 2 for key exchange
# - Perfect Forward Secrecy enabled
#
# Hub-Spoke Integration:
# ┌─────────────────────────────────────────────────────────┐
# │ On-Premises (192.168.0.0/16)                           │
# └────────────────────────┬────────────────────────────────┘
#                          │ IPsec Tunnel
#                          ▼
# ┌─────────────────────────────────────────────────────────┐
# │ Hub VNet (10.55.0.0/16)                                 │
# │ ├─ Virtual Network Gateway (VPN endpoint)              │
# │ ├─ Firewall (traffic inspection)                       │
# │ └─ Bastion (management access)                         │
# └──────────────┬──────────────────┬───────────────────────┘
#                │                  │
#       Peering (Gateway Transit)   │
#                │                  │
#                ▼                  ▼
# ┌──────────────────────┐  ┌──────────────────────┐
# │ Dev Spoke            │  │ UAT Spoke            │
# │ (10.56.0.0/16)       │  │ (10.57.0.0/16)       │
# │ ├─ AKS               │  │ ├─ AKS               │
# │ ├─ PostgreSQL        │  │ ├─ PostgreSQL        │
# │ └─ Storage           │  │ └─ Storage           │
# └──────────────────────┘  └──────────────────────┘
#
# Spoke → On-Premises Traffic Flow:
# 1. Spoke VNet has peering with "use_remote_gateways = true"
# 2. Hub VNet has peering with "allow_gateway_transit = true"
# 3. Spoke VM sends packet to 192.168.40.10 (on-prem)
# 4. Azure routing: Next hop = Virtual Network Gateway
# 5. Packet routes through hub's VPN gateway
# 6. VPN gateway encrypts and sends through tunnel
# 7. On-prem receives and decrypts
#
# On-Premises → Spoke Traffic Flow:
# 1. On-prem host sends to 10.56.16.10 (spoke AKS)
# 2. On-prem VPN device encrypts and sends to Azure
# 3. Azure VPN gateway receives and decrypts
# 4. Azure routing: Next hop = VNet peering to spoke
# 5. Packet delivered to spoke VM
#
# BGP (Border Gateway Protocol):
# This configuration uses static routing (enable_bgp = false)
# - Routes manually defined in Local Network Gateway
# - Simpler configuration
# - Suitable for small number of routes
# - No dynamic route updates
#
# For BGP (not used here):
# - Would set enable_bgp = true
# - Requires BGP configuration on both sides
# - Dynamic route exchange
# - Better for large networks or route changes
#
# High Availability:
# Current Configuration: Single tunnel (single point of failure)
# - If on-prem VPN device fails → VPN down
# - If Azure gateway fails → Azure handles redundancy
#
# For HA (future enhancement):
# - Deploy second on-prem VPN device
# - Create second Local Network Gateway
# - Create second VPN connection
# - Azure automatically load balances and fails over
# ==========================================

resource "azurerm_virtual_network_gateway_connection" "s2s-vpn-connection" {
  name = var.name
  location = var.location
  resource_group_name = var.resourcegroup

  # ==========================================
  # Connection Type
  # ==========================================
  # Type: IPsec (Site-to-Site VPN)
  # Other types: Vnet2Vnet, ExpressRoute

  type = "IPsec"

  # ==========================================
  # Azure Side: Virtual Network Gateway
  # ==========================================
  # The VPN gateway in Azure (hub VNet)
  # This gateway:
  # - Receives connections from on-premises
  # - Encrypts/decrypts IPsec traffic
  # - Routes traffic between Azure and on-prem
  # - Has public IP for tunnel endpoint

  virtual_network_gateway_id = var.vpn-gwy

  # ==========================================
  # On-Premises Side: Local Network Gateway
  # ==========================================
  # Logical representation of on-premises network
  # Contains:
  # - On-prem VPN device public IP
  # - On-prem network CIDRs
  # - Used for routing and connection establishment

  local_network_gateway_id = var.local-gwy

  # ==========================================
  # Authentication: Pre-Shared Key
  # ==========================================
  # Secret key for IPsec authentication
  # MUST match exactly on both Azure and on-premises
  # 
  # Security:
  # - Stored in Azure Key Vault
  # - Retrieved via module-keyvault-data
  # - Never hardcoded in configuration
  # - Marked sensitive in Terraform
  #
  # Key Requirements:
  # - Minimum 8 characters (recommend 32+)
  # - Complex mix of characters
  # - Same key on both sides (case-sensitive)
  # - Rotate regularly

  shared_key = var.shared-key

  # ==========================================
  # BGP Configuration
  # ==========================================
  # Border Gateway Protocol for dynamic routing
  # 
  # This infrastructure: Static routing (false)
  # - Routes defined in Local Network Gateway
  # - Manual route management
  # - Simpler for small deployments
  #
  # If BGP enabled (true):
  # - Automatic route exchange
  # - Better for large networks
  # - Requires BGP ASN configuration
  # - More complex setup

  enable_bgp = false

  # ==========================================
  # IKE Protocol Version
  # ==========================================
  # IKEv2 (Internet Key Exchange version 2)
  # - Modern protocol
  # - Better security than IKEv1
  # - More efficient
  # - Required by most modern VPN devices
  #
  # On-premises VPN device must support IKEv2
  # If device only supports IKEv1, change to "IKEv1"

  connection_protocol = "IKEv2"
}

# ==========================================
# Connection Establishment Process
# ==========================================
# After Terraform creates this resource:
#
# Automatic Steps (Azure initiates):
# 1. Azure VPN Gateway contacts on-prem public IP (UDP 500)
# 2. IKE Phase 1 begins:
#    - Authenticate using pre-shared key
#    - Negotiate encryption algorithms
#    - Establish IKE Security Association
# 3. IKE Phase 2 begins:
#    - Negotiate IPsec parameters
#    - Create IPsec Security Association
#    - Establish encrypted tunnel
# 4. Tunnel status changes to "Connected"
# 5. Traffic can flow
#
# Timing:
# - Initial connection: 1-2 minutes
# - Reconnection after failure: 30-60 seconds
# - DPD (Dead Peer Detection) timeout: 10 seconds
#
# Monitoring Connection Status:
# ```bash
# # Check connection status
# az network vpn-connection show \
#   --resource-group jc-default-hub-rg \
#   --name jc-default-hub-s2s \
#   --query connectionStatus
#
# # Possible values:
# # "Connected" - Tunnel established and working
# # "Not Connected" - Tunnel down (check configuration)
# # "Connecting" - Negotiation in progress (wait)
# # "Unknown" - Unable to determine (check gateway)
# ```
#
# Connection Statistics:
# ```bash
# # View data transfer
# az network vpn-connection show \
#   --resource-group jc-default-hub-rg \
#   --name jc-default-hub-s2s \
#   --query "{Egress:egressBytesTransferred, Ingress:ingressBytesTransferred}"
#
# # View connection details
# az network vpn-connection show \
#   --resource-group jc-default-hub-rg \
#   --name jc-default-hub-s2s \
#   --query "{Status:connectionStatus, Protocol:connectionProtocol, BGP:enableBgp}"
# ```
# ==========================================

# ==========================================
# Testing Connectivity After Connection
# ==========================================
# Once connection shows "Connected":
#
# Test 1: Ping from Azure to On-Premises
# ```bash
# # From hub or spoke VM
# ping 192.168.40.10  # On-prem IP
#
# # Should succeed if:
# # - VPN tunnel connected
# # - On-prem allows ICMP
# # - NSG allows outbound
# # - On-prem firewall allows inbound
# ```
#
# Test 2: Ping from On-Premises to Azure
# ```bash
# # From on-prem host
# ping 10.56.16.10  # Azure spoke VM
#
# # Should succeed if:
# # - VPN tunnel connected
# # - On-prem has routes to Azure CIDRs
# # - Azure NSG allows inbound ICMP
# ```
#
# Test 3: Check Routes from Azure VM
# ```bash
# # View effective routes
# az network nic show-effective-route-table \
#   --ids /subscriptions/.../networkInterfaces/vm-nic \
#   --query "[?addressPrefix[0]=='192.168.40.0/24']"
#
# # Should show:
# # - Next Hop Type: VirtualNetworkGateway
# # - Next Hop IP: (gateway IPs)
# # - State: Active
# ```
#
# Test 4: Test Application Connectivity
# ```bash
# # From Azure VM to on-prem service
# curl http://192.168.40.50:8080/health
# psql -h 192.168.43.100 -U user -d database
# ssh user@192.168.30.20
#
# # Should work if:
# # - VPN tunnel connected
# # - Firewall rules allow traffic
# # - Application listening
# ```
#
# Test 5: Verify Encryption
# ```bash
# # Check IPsec SA (Security Association)
# # From on-prem VPN device
# show crypto ipsec sa  # Cisco
# show security ipsec security-associations  # Juniper
#
# # Should show:
# # - Active SA
# # - Encryption algorithm: AES-256
# # - Packet counters incrementing
# ```
# ==========================================

# ==========================================
# Troubleshooting Connection Issues
# ==========================================
# Connection Stuck in "Connecting":
#
# Issue 1: Pre-shared key mismatch
# Solution:
# - Verify key matches exactly on both sides
# - Check for spaces or special characters
# - Re-enter key on both sides if needed
#
# Issue 2: On-prem firewall blocking
# Solution:
# - Allow UDP 500 (IKE) inbound
# - Allow UDP 4500 (NAT-T) inbound
# - Allow ESP (IP protocol 50) inbound
# - Check firewall logs for drops
#
# Issue 3: Wrong on-prem public IP
# Solution:
# - Verify Local Network Gateway has correct IP
# - Test: ping on-prem public IP from internet
# - Check if NAT is involved
# - Update Local Network Gateway if wrong
#
# Issue 4: IKE version mismatch
# Solution:
# - Check on-prem device supports IKEv2
# - If not, change connection_protocol to "IKEv1"
# - Verify IKE policy on on-prem device
#
# Connection Drops Frequently:
#
# Issue 1: Network instability
# Solution:
# - Check ISP connection quality
# - Monitor for packet loss
# - Review VPN device logs
# - Consider backup connection
#
# Issue 2: DPD timeout too aggressive
# Solution:
# - Adjust Dead Peer Detection settings
# - Increase timeout values
# - Configure on both sides
#
# Issue 3: NAT traversal issues
# Solution:
# - Ensure UDP 4500 allowed
# - Check NAT-T settings on device
# - Verify no NAT conflicts
#
# Cannot Reach On-Premises:
#
# Issue 1: Missing routes
# Solution:
# - Add on-prem CIDR to Local Network Gateway
# - Check Azure VM's effective routes
# - Verify on-prem has routes to Azure
#
# Issue 2: NSG blocking traffic
# Solution:
# - Check Azure NSG rules
# - Allow on-prem CIDRs in NSG
# - Check both inbound and outbound rules
#
# Issue 3: On-prem firewall blocking
# Solution:
# - Check on-prem firewall rules
# - Allow Azure CIDRs through firewall
# - Review firewall logs for drops
#
# Cannot Reach Azure from On-Premises:
#
# Issue 1: No route to Azure
# Solution:
# - Add routes to Azure CIDRs on on-prem
# - Point routes to VPN device
# - Verify route distribution
#
# Issue 2: Spoke peering misconfigured
# Solution:
# - Check use_remote_gateways on spoke
# - Check allow_gateway_transit on hub
# - Verify peering status is "Connected"
# ==========================================

# ==========================================
# Maintenance and Updates
# ==========================================
# Updating Pre-Shared Key:
# 1. Update key in Azure Key Vault
# 2. Update key on on-prem VPN device
# 3. Run: terraform apply
# 4. VPN reconnects with new key
# 5. Downtime: 30-60 seconds
#
# Scheduled Maintenance:
# - Plan for brief downtime (1-2 minutes)
# - Notify users of potential connectivity loss
# - Schedule during maintenance window
# - Test thoroughly after changes
#
# Monitoring:
# - Enable diagnostic logs
# - Monitor connection status
# - Alert on disconnections
# - Track data transfer metrics
# - Review VPN device logs
#
# Performance Tuning:
# - Monitor bandwidth utilization
# - Check for packet loss
# - Adjust gateway SKU if needed
# - Consider ExpressRoute for high bandwidth
# - Enable compression if beneficial
#
# High Availability:
# For production, consider:
# - Active-active gateway configuration
# - Multiple on-prem VPN devices
# - Redundant connections
# - Automatic failover
# - Load balancing across tunnels
# ==========================================