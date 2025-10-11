# ==========================================
# Virtual Network Gateway Outputs
# ==========================================
# Exports the gateway resource ID for creating VPN connections

output "id" {
  description = <<-EOT
    Resource ID of the virtual network gateway.
    
    Used to create VPN connection resources that link this gateway
    to local network gateways (representing on-premises).
    
    Usage in VPN Connection:
    ```hcl
    module "s2s_connection" {
      source  = "../module-az-s2s"
      name    = "jc-default-hub-s2s"
      vpn-gwy = module.virtual_network_gwy.id  # This output
      local-gwy = module.local_network_gwy.id
      shared-key = module.shared-key.value
      # ... config
    }
    ```
    
    Verification:
    ```bash
    # Check gateway status
    az network vnet-gateway show \
      --resource-group jc-default-hub-rg \
      --name jc-default-hub-vnetgwy \
      --query "{Name:name, State:provisioningState, Type:gatewayType, SKU:sku.name}" \
      --output table
    
    # Get public IP
    az network vnet-gateway show \
      --resource-group jc-default-hub-rg \
      --name jc-default-hub-vnetgwy \
      --query "ipConfigurations[0].publicIpAddress.id" -o tsv | \
      xargs az network public-ip show --ids --query ipAddress -o tsv
    ```
  EOT
  value       = azurerm_virtual_network_gateway.vpn-gwy.id
}