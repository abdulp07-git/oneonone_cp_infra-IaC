# ==========================================
# Azure Private DNS Zone Configuration Variables
# ==========================================
# This module creates a Private DNS Zone for internal name resolution
# within Azure Virtual Networks and peered networks.
#
# Architecture Role:
# Private DNS zones enable name resolution for:
# - Private endpoints (storage, databases, services)
# - Private AKS cluster API servers
# - Internal services without public DNS
# - Custom domain names for private resources
#
# Private DNS vs Public DNS:
#
# Public DNS (Azure DNS):
# - Internet-facing domain names
# - Accessible from anywhere
# - Used for: websites, APIs, public services
# - Example: api.example.com → public IP
#
# Private DNS (this module):
# - Internal-only name resolution
# - Only accessible from linked VNets
# - Used for: private endpoints, internal services
# - Example: storage.privatelink.blob.core.windows.net → private IP
#
# How Private DNS Works:
# 1. Create Private DNS Zone (this module)
# 2. Link zone to VNets (module-az-dns-zone-link)
# 3. Create DNS records (automatic for private endpoints)
# 4. VMs in linked VNets resolve names via private DNS
#
# Name Resolution Flow:
# VM in VNet → Azure DNS (168.63.129.16) →
# Private DNS Zone → Private IP address
#
# Common Private DNS Zones in This Infrastructure:
#
# 1. AKS Private Cluster:
#    Zone: <guid>.privatelink.<region>.azmk8s.io
#    Purpose: Resolve AKS API server private endpoint
#    Created by: AKS automatically (private_dns_zone_id = "System")
#    Linked to: Hub, spoke, and common VNets
#
# 2. PostgreSQL Flexible Server:
#    Zone: <name>.postgres.database.azure.com
#    Purpose: Resolve database private endpoint
#    Created by: PostgreSQL module
#    Linked to: Hub VNet (for bastion access)
#
# 3. Storage Account (Blob):
#    Zone: privatelink.blob.core.windows.net
#    Purpose: Resolve blob storage private endpoint
#    Created by: This module (in hub)
#    Linked to: Hub and spoke VNets
#
# 4. Grafana:
#    Zone: privatelink.grafana.azure.com
#    Purpose: Resolve Grafana private endpoint
#    Created by: This module (in hub)
#    Linked to: Hub VNet
#
# Private Endpoint Integration:
# When you create a private endpoint, Azure automatically creates
# DNS records in the associated private DNS zone:
#
# Example (Storage Account):
# 1. Create private endpoint for storage account
# 2. Associate with privatelink.blob.core.windows.net zone
# 3. Azure creates A record:
#    storageaccount.blob.core.windows.net → CNAME → 
#    storageaccount.privatelink.blob.core.windows.net → 10.x.x.x
#
# Benefits:
# - No need to modify /etc/hosts or local DNS
# - Automatic DNS updates when endpoints change
# - Works across peered VNets
# - Supports Azure services' standard FQDNs
#
# Zone Linking Strategy:
# Private DNS zones are created centrally (hub) and linked to:
# - Hub VNet (where bastion and management VMs reside)
# - Spoke VNets (where application workloads run)
# - Common VNet (where shared services like vault reside)
#
# This allows all resources to resolve private endpoint names.
# ==========================================

variable "name" {
  description = <<-EOT
    Name of the Private DNS Zone.
    
    The zone name determines what domains can be resolved:
    - Must follow DNS naming conventions
    - Typically matches Azure service private link zones
    - Custom zones for internal services
    
    Azure Private Link Zone Names:
    Different Azure services use specific zone names for private endpoints:
    
    - Storage (Blob): privatelink.blob.core.windows.net
    - Storage (File): privatelink.file.core.windows.net
    - Storage (Table): privatelink.table.core.windows.net
    - Storage (Queue): privatelink.queue.core.windows.net
    - SQL Database: privatelink.database.windows.net
    - PostgreSQL: privatelink.postgres.database.azure.com
    - MySQL: privatelink.mysql.database.azure.com
    - Cosmos DB: privatelink.documents.azure.com
    - Key Vault: privatelink.vaultcore.azure.net
    - AKS: privatelink.<region>.azmk8s.io
    - Container Registry: privatelink.azurecr.io
    - App Service: privatelink.azurewebsites.net
    - Service Bus: privatelink.servicebus.windows.net
    - Event Hub: privatelink.servicebus.windows.net
    - Grafana: privatelink.grafana.azure.com
    - Monitor (Log Analytics): privatelink.monitor.azure.com
    
    Zone Name Format:
    - Azure services: privatelink.<service>.azure.com
    - Custom services: <your-domain>.internal
    
    Examples in this infrastructure:
    1. "privatelink.blob.core.windows.net"
       - For: Storage account private endpoints
       - Resolves: <storage>.blob.core.windows.net → private IP
       - Used by: Front Door, AKS accessing blob storage
    
    2. "privatelink.grafana.azure.com"
       - For: Azure Managed Grafana private endpoint
       - Resolves: grafana instance → private IP
       - Used by: Accessing Grafana from hub VNet
    
    3. "<db-name>.postgres.database.azure.com"
       - For: PostgreSQL Flexible Server
       - Resolves: database server → private IP
       - Used by: AKS pods, bastion VM accessing database
    
    4. "<guid>.privatelink.<region>.azmk8s.io"
       - For: AKS private cluster API server
       - Resolves: API server → private IP
       - Used by: kubectl, build agents accessing AKS
    
    Custom Zone Names:
    For internal services not using Azure private endpoints:
    - company.internal
    - services.local
    - app.private
    
    Zone Name Selection:
    - Azure services: Use official privatelink zone name (required)
    - Custom services: Use descriptive internal domain
    - Avoid conflicts with public DNS zones
    - Consider zone hierarchy for organization
    
    DNS Resolution Behavior:
    When VM queries: storage.blob.core.windows.net
    
    With Private DNS Zone:
    1. Query sent to Azure DNS (168.63.129.16)
    2. Azure checks linked private DNS zones
    3. Finds privatelink.blob.core.windows.net zone
    4. Returns: CNAME to storage.privatelink.blob.core.windows.net
    5. Resolves to private IP (10.x.x.x)
    
    Without Private DNS Zone:
    1. Query sent to Azure DNS
    2. Resolves to public IP
    3. Traffic goes to public endpoint (if enabled)
    
    Best Practices:
    - Create zones centrally in hub resource group
    - Link zones to all VNets that need resolution
    - Use Azure's standard zone names for services
    - Don't create zones for services you're not using
    - Document zone purpose and linked VNets
  EOT
  type    = string
  default = ""
}

variable "resourcegroup" {
  description = <<-EOT
    Resource group name where the Private DNS Zone will be created.
    
    Typically the hub resource group for centralized DNS management.
    Private DNS zones are global resources within a region, but:
    - Must be created in a resource group
    - Can be linked to VNets in any subscription
    - Best practice: Central management in hub
    
    Example: "jc-default-hub-rg"
    
    Zone Organization Strategies:
    
    1. Centralized (this approach):
       - All zones in hub resource group
       - Pros: Single management point, easy governance
       - Cons: Hub subscription has dependency
    
    2. Distributed:
       - Zones in each spoke resource group
       - Pros: Environment isolation, independent management
       - Cons: More complex, potential duplication
    
    3. Dedicated DNS Resource Group:
       - Separate RG just for DNS zones
       - Pros: Clear separation, specialized RBAC
       - Cons: Additional RG to manage
    
    In this infrastructure:
    - Common zones created in hub (blob storage, grafana)
    - Service-specific zones in spoke (postgres databases)
    - AKS zones in node resource group (managed by AKS)
    
    RBAC Considerations:
    Zone in hub resource group allows:
    - Network admins to manage DNS centrally
    - Application teams to link to their VNets
    - Separation of concerns (DNS vs applications)
    
    Cross-Subscription Linking:
    Private DNS zones can be linked to VNets in different subscriptions:
    - Zone in Subscription A, Hub RG
    - Linked to VNet in Subscription B, Spoke RG
    - Requires appropriate RBAC permissions
  EOT
  type    = string
  default = ""
}

variable "tags" {
  description = <<-EOT
    Resource tags for the Private DNS Zone.
    
    Standard tags for tracking and management:
    - Application: "jcapp"
    - Owner: "enfin"
    - Environment: "hub" or "shared"
    - Stack: "hub" or "spoke"
    - ManagedBy: "terraform"
    - Purpose: "private-endpoint-dns" or service name
    
    Tags are used for:
    - Cost allocation and reporting
    - Resource organization and filtering
    - Policy enforcement
    - Automation and governance
    - Access control via tag-based policies
    
    DNS Zone specific tags:
    - LinkedVNets: List of linked VNet names (documentation)
    - Service: Azure service this zone supports
    - DNSType: "private" (vs "public")
    
    Example tags:
    {
      Application = "jcapp"
      Owner       = "enfin"
      Environment = "hub"
      Stack       = "networking"
      ManagedBy   = "terraform"
      Purpose     = "blob-storage-private-endpoint"
      Service     = "storage-blob"
    }
    
    Tags help identify:
    - Which zones are for which services
    - Which environments zones support
    - Who to contact for DNS issues
    - Cost tracking for DNS services
    
    Note: Private DNS zones have minimal cost (~$0.50/zone/month)
    Tags primarily for organization rather than cost tracking.
  EOT
  type        = map(string)
  default     = {}
}