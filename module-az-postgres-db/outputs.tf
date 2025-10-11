# ==========================================
# PostgreSQL Flexible Server Outputs
# ==========================================
# These outputs provide essential information for DNS configuration
# and database connection management

# ==========================================
# Private DNS Zone Name
# ==========================================
output "postgres-pvt-dns" {
  description = <<-EOT
    Name of the private DNS zone created for PostgreSQL.
    Format: <n>.postgres.database.azure.com
    
    Used by:
    - spoke-links.tf: Create DNS link to hub VNet for management access
    - Enables Bastion VM to resolve PostgreSQL FQDN to private IP
    - Allows database access from hub network for administration
    
    DNS Resolution:
    - Within spoke VNet: Resolved automatically (linked in this module)
    - Within hub VNet: Requires additional DNS link (created in spoke-links.tf)
    
    Connection from Applications:
    - Host: <server-name>.postgres.database.azure.com
    - Port: 5432 (default PostgreSQL port)
    - SSL Mode: require (enforced by Azure)
    
    Example:
    - DNS Zone: jc-dev-app.postgres.database.azure.com
    - Connection: postgresql://admin:password@jc-dev-app-postgresql.jc-dev-app.postgres.database.azure.com:5432/mydb?sslmode=require
    
    Management Access:
    - Bastion VM connects via hub VNet → spoke peering → PostgreSQL
    - DNS link in hub ensures name resolution works
    - Enables psql, pgAdmin, and other tools from Bastion
  EOT
  value = azurerm_private_dns_zone.postgres-pvt-dns.name
}