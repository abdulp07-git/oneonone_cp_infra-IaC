# ==========================================
# Azure Private DNS Zone Outputs
# ==========================================
# Exports zone name and ID for use in dependent modules.
#
# The outputs are used by:
# - module-az-dns-zone-link: To link zone to VNets
# - Private endpoint modules: To associate endpoints with zone
# - Monitoring and diagnostics: To track DNS metrics
# - Documentation: To map zones to services
# ==========================================

output "name" {
  description = <<-EOT
    The name of the Private DNS Zone.
    
    This output is used by dependent modules to reference the zone:
    
    1. DNS Zone Link Module (module-az-dns-zone-link):
       Links the zone to VNets for name resolution.
       
       Example:
       module "blob_hub_dns_link" {
         source      = "../module-az-dns-zone-link"
         dnszonename = module.blob_pvt_dns.name
         vnetid      = module.hub_vnet.id
       }
       
       This enables VMs in hub VNet to resolve blob storage private endpoints.
    
    2. Private Endpoint Configuration:
       Associates private endpoints with the DNS zone.
       
       Example:
       resource "azurerm_private_endpoint" "storage" {
         # ... endpoint config ...
         
         private_dns_zone_group {
           name                 = "storage-dns-group"
           private_dns_zone_ids = [module.blob_pvt_dns.id]
         }
       }
       
       This creates DNS records automatically when endpoint is created.
    
    3. Multi-VNet Linking:
       Same zone linked to multiple VNets for shared resolution.
       
       Example:
       # Link to hub VNet
       module "blob_hub_link" {
         dnszonename = module.blob_pvt_dns.name
         vnetid      = module.hub_vnet.id
       }
       
       # Link to dev spoke VNet
       module "blob_dev_link" {
         dnszonename = module.blob_pvt_dns.name
         vnetid      = module.dev_spoke_vnet.id
       }
       
       Now both hub and dev spoke can resolve the same private endpoints.
    
    4. DNS Queries and Troubleshooting:
       Used to verify zone configuration and records.
       
       Azure CLI:
       ZONE_NAME=$(terraform output -raw zone_name)
       
       # List all records in zone
       az network private-dns record-set list \
         --zone-name $ZONE_NAME \
         --resource-group jc-default-hub-rg
       
       # Check specific record
       az network private-dns record-set a show \
         --zone-name $ZONE_NAME \
         --resource-group jc-default-hub-rg \
         --name mystorageacct
    
    Zone Name Examples:
    - privatelink.blob.core.windows.net (blob storage)
    - privatelink.grafana.azure.com (grafana)
    - jc-dev-app.postgres.database.azure.com (postgres)
    - abc123.privatelink.centralindia.azmk8s.io (AKS)
    
    Usage Pattern:
    Create zone → Link to VNets → Create private endpoints → 
    DNS records auto-created → VMs resolve names
  EOT
  value = azurerm_private_dns_zone.dnszone.name
}

output "id" {
  description = <<-EOT
    The resource ID of the Private DNS Zone.
    
    Used for:
    - Private endpoint DNS zone group associations
    - RBAC assignments (DNS zone contributor role)
    - Diagnostic settings and monitoring
    - Cross-module references
    
    Format:
    /subscriptions/{subscription-id}/resourceGroups/{rg}/providers/Microsoft.Network/privateDnsZones/{zone-name}
    
    Example:
    /subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-default-hub-rg/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net
    
    Usage in private endpoint:
    
    resource "azurerm_private_endpoint" "example" {
      # ... other configuration ...
      
      private_dns_zone_group {
        name = "dns-zone-group"
        private_dns_zone_ids = [
          module.blob_pvt_dns.id  # ← Uses this output
        ]
      }
    }
    
    When private endpoint is created:
    - Azure automatically creates A record in this zone
    - Record points to private endpoint's private IP
    - VMs in linked VNets resolve to private IP
    - No manual DNS record creation needed
    
    RBAC Usage:
    Grant permissions for zone management:
    
    az role assignment create \
      --role "Private DNS Zone Contributor" \
      --assignee <user-or-service-principal> \
      --scope <zone-id>
    
    Monitoring Usage:
    Configure diagnostics for DNS query logs:
    
    az monitor diagnostic-settings create \
      --resource <zone-id> \
      --name dns-diagnostics \
      --logs '[{"category":"QueryCapture","enabled":true}]' \
      --workspace <log-analytics-id>
    
    Cross-Subscription Access:
    Zone ID used when linking to VNets in different subscriptions:
    - Zone in Subscription A (hub)
    - Link to VNet in Subscription B (spoke)
    - ID provides full resource path for linking
  EOT
  value = azurerm_private_dns_zone.dnszone.id
}