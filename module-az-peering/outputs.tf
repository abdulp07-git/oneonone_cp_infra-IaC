# ==========================================
# VNet Peering Outputs
# ==========================================
# This module does not define outputs as VNet peering connections
# are typically not referenced by other modules.
#
# Peering Management:
# - Peerings are identified by name in Azure portal
# - View status: Virtual Networks → Peerings
# - Monitor connectivity: Network Watcher → Connection Monitor
#
# Peering State Information:
# 1. Azure Portal:
#    - Navigate to VNet → Peerings
#    - View peering status: Connected, Disconnected, Initiated
#    - Check sync state: Synchronized
#
# 2. Peering States:
#    - Connected: Both sides configured, traffic flowing
#    - Disconnected: Configuration error or VNet deleted
#    - Initiated: Cross-subscription peering awaiting acceptance
#
# 3. Common Issues:
#    - Disconnected: Check if remote VNet exists
#    - Gateway issues: Verify gateway exists if use_remote_gateways = true
#    - CIDR overlap: Ensure no overlapping address spaces
#    - Invalid configuration: Check bilateral peering settings match
#
# Monitoring Peering:
# 1. Check Peering Status:
#    az network vnet peering show \
#      --resource-group <rg> \
#      --vnet-name <vnet> \
#      --name <peering-name>
#
# 2. Test Connectivity:
#    - Deploy test VMs in both VNets
#    - Ping private IPs across VNets
#    - Check NSG rules allow traffic
#    - Verify route tables don't block
#
# 3. Network Watcher:
#    - Use Connection Monitor for automated testing
#    - Check connectivity between VNet resources
#    - Monitor latency and packet loss
#
# Troubleshooting Checklist:
# 1. Bilateral Configuration:
#    - Both directions configured? (Hub→Spoke AND Spoke→Hub)
#    - Settings complementary? (allow_gateway_transit ↔ use_remote_gateways)
#
# 2. Address Space:
#    - No CIDR overlap between peered VNets?
#    - Hub: 10.55.0.0/16
#    - Dev: 10.56.0.0/16
#    - UAT: 10.57.0.0/16
#    - Common: 10.75.0.0/16
#
# 3. Gateway Configuration:
#    - Gateway exists in hub before spoke peering?
#    - Spoke doesn't have its own gateway?
#    - Hub allows gateway transit?
#    - Spoke uses remote gateways?
#
# 4. NSG and Route Tables:
#    - NSGs allow required traffic?
#    - Route tables don't drop peered traffic?
#    - UDR doesn't override peering routes?
#
# 5. Service Endpoints:
#    - Service endpoints configured if needed?
#    - Private endpoints in correct subnets?
#
# Hub-Spoke Verification:
# After creating all peerings, verify:
#
# 1. Hub can reach all spokes:
#    - From hub VM, ping spoke private IPs
#    - Should succeed (check NSG if fails)
#
# 2. Spoke can reach hub:
#    - From spoke VM, ping hub private IPs
#    - Should succeed
#
# 3. Spoke can reach on-premises (via hub gateway):
#    - From spoke VM, ping on-premises IP
#    - Should succeed if VPN tunnel up
#
# 4. Spoke cannot reach other spokes directly:
#    - From dev VM, ping uat VM
#    - Should fail (no direct peering)
#
# 5. Spoke can reach common:
#    - From spoke VM, ping common VM
#    - Should succeed
#
# 6. AKS outbound via firewall:
#    - From AKS pod, check external IP
#    - Should show firewall public IP (SNAT)
#
# Peering Metrics:
# Available in Azure Monitor:
# - Bytes In/Out: Data transferred across peering
# - Dropped Packets: Indicates configuration issues
# - Peering State: Connected vs Disconnected
#
# Cost Considerations:
# - Regional peering: First 1 TB free, then tiered pricing
# - Global peering: Higher costs (inter-region transfer)
# - Charges apply to both ingress and egress
# - Monitor data transfer to optimize costs
# ==========================================