# ==========================================
# Local Network Gateway Outputs
# ==========================================
# Exports the resource ID for use in creating the VPN connection
# that links this local network gateway to the virtual network gateway.

# ==========================================
# Local Network Gateway Resource ID
# ==========================================
# The resource ID is required by the VPN connection resource
# to establish the site-to-site VPN tunnel.
#
# Format:
# /subscriptions/{sub-id}/resourceGroups/{rg}/providers/Microsoft.Network/localNetworkGateways/{name}
#
# This output is used by the VPN connection module (module-az-s2s)
# to create the IPsec tunnel configuration.
output "id" {
  description = <<-EOT
    Resource ID of the local network gateway.
    
    This ID is used to create the VPN connection that establishes
    the IPsec tunnel between Azure and on-premises.
    
    Usage in VPN Connection Module:
    ```hcl
    # In module-az-s2s (VPN connection module)
    resource "azurerm_virtual_network_gateway_connection" "s2s" {
      name                       = "jc-default-hub-s2s"
      virtual_network_gateway_id = var.vpn_gateway_id      # Azure side
      local_network_gateway_id   = var.local_gateway_id    # This output
      type                       = "IPsec"
      shared_key                 = var.shared_key
      # ... other configuration
    }
    ```
    
    Connection Creation Flow:
    1. Hub module creates Virtual Network Gateway
    2. Hub module creates Local Network Gateway (this resource)
    3. Hub module outputs both gateway IDs
    4. VPN connection module receives both IDs
    5. VPN connection module links them together
    6. IPsec tunnel established
    
    What This Enables:
    Once the connection is created using this ID:
    - Azure VMs can reach on-premises networks
    - On-premises hosts can reach Azure VNets
    - Encrypted IPsec tunnel protects traffic
    - Automatic routing between Azure and on-prem
    
    Resource Hierarchy:
    ```
    Virtual Network Gateway (Azure VPN endpoint)
           ↕ (linked by VPN Connection)
    Local Network Gateway (on-prem representation, this resource)
    ```
    
    Verification After Connection:
    ```bash
    # Check if local network gateway exists
    az network local-gateway show \
      --resource-group jc-default-hub-rg \
      --name jc-default-hub-localnetgwy
    
    # View configuration
    az network local-gateway show \
      --resource-group jc-default-hub-rg \
      --name jc-default-hub-localnetgwy \
      --query "{Name:name, GatewayIP:gatewayIpAddress, AddressSpaces:localNetworkAddressSpace.addressPrefixes}"
    
    # Expected output:
    {
      "Name": "jc-default-hub-localnetgwy",
      "GatewayIP": "203.115.106.82",
      "AddressSpaces": [
        "192.168.40.0/24",
        "192.168.43.0/24",
        "192.168.30.0/24"
      ]
    }
    ```
    
    Check VPN Connection Status:
    ```bash
    # List all connections using this local gateway
    az network vpn-connection list \
      --resource-group jc-default-hub-rg \
      --query "[?localNetworkGateway2.id=='{this-id}'].{Name:name, Status:connectionStatus}"
    
    # Check specific connection
    az network vpn-connection show \
      --resource-group jc-default-hub-rg \
      --name jc-default-hub-s2s \
      --query connectionStatus
    
    # Should return: "Connected"
    ```
    
    Troubleshooting with Resource ID:
    
    1. Verify Local Gateway Configuration:
    ```bash
    # Get full details
    az network local-gateway show --ids {this-id}
    
    # Verify on-prem IP is correct
    az network local-gateway show --ids {this-id} \
      --query gatewayIpAddress -o tsv
    
    # Verify address spaces
    az network local-gateway show --ids {this-id} \
      --query localNetworkAddressSpace.addressPrefixes
    ```
    
    2. Check Connection Using This Gateway:
    ```bash
    # Find all connections referencing this local gateway
    az network vpn-connection list \
      --query "[?contains(localNetworkGateway2.id, '{gateway-name}')]"
    
    # Get connection details
    az network vpn-connection show \
      --ids {connection-id} \
      --query "{Status:connectionStatus, EgressBytes:egressBytesTransferred, IngressBytes:ingressBytesTransferred}"
    ```
    
    3. Monitor Traffic Through This Gateway:
    ```bash
    # View metrics
    az monitor metrics list \
      --resource {this-id} \
      --metric TunnelAverageBandwidth \
      --start-time 2025-01-01T00:00:00Z \
      --end-time 2025-01-02T00:00:00Z
    ```
    
    Updating Local Gateway Configuration:
    If on-premises configuration changes:
    
    1. Update Variables:
    ```hcl
    # Change on-prem public IP
    onprem-pip = "203.115.106.99"  # New IP
    
    # Or add new on-prem networks
    onprem-cidr = [
      "192.168.40.0/24",
      "192.168.43.0/24",
      "192.168.30.0/24",
      "192.168.50.0/24"  # New network
    ]
    ```
    
    2. Apply Changes:
    ```bash
    terraform apply
    ```
    
    3. Verify Update:
    ```bash
    az network local-gateway show --ids {this-id}
    ```
    
    Impact of Changes:
    - Adding CIDRs: No downtime, routes added automatically
    - Changing IP: Brief VPN disconnection (30-60 seconds)
    - Removing CIDRs: No downtime, routes removed automatically
    
    Deleting Local Network Gateway:
    Warning: Cannot delete while VPN connection exists
    
    Steps to delete:
    1. Delete VPN connection first
    2. Then delete local network gateway
    3. Then delete virtual network gateway (if needed)
    
    ```bash
    # Must delete in order:
    az network vpn-connection delete \
      --resource-group jc-default-hub-rg \
      --name jc-default-hub-s2s
    
    # Wait for deletion to complete, then:
    az network local-gateway delete --ids {this-id}
    ```
    
    High Availability Considerations:
    For redundant VPN setup:
    - Create second local network gateway
    - Point to second on-prem VPN device
    - Create second VPN connection
    - Configure active-active or active-passive
    
    Example:
    ```hcl
    # Primary local gateway (this one)
    module "local_gwy_primary" {
      source      = "../module-az-local-network-gwy"
      name        = "jc-hub-localnetgwy-primary"
      onprem-pip  = "203.115.106.82"  # Primary WAN IP
      # ... config
    }
    
    # Secondary local gateway
    module "local_gwy_secondary" {
      source      = "../module-az-local-network-gwy"
      name        = "jc-hub-localnetgwy-secondary"
      onprem-pip  = "203.115.106.83"  # Secondary WAN IP
      # ... config
    }
    
    # Create two VPN connections
    # Azure routes automatically failover
    ```
    
    Cost Considerations:
    - Local network gateway itself: No cost
    - Cost is for virtual network gateway (hourly)
    - Cost is for data transfer over VPN
    - No additional cost for multiple local gateways
    
    Related Resources:
    - Virtual Network Gateway: Azure VPN endpoint
    - VPN Connection: Links the two gateways
    - GatewaySubnet: Where VPN gateway is deployed
    - Public IP: Attached to virtual network gateway
    
    Documentation:
    - Azure VPN Gateway: https://docs.microsoft.com/azure/vpn-gateway/
    - Site-to-Site: https://docs.microsoft.com/azure/vpn-gateway/vpn-gateway-howto-site-to-site-resource-manager-portal
  EOT
  value       = azurerm_local_network_gateway.local-ngwy.id
}