resource "azurerm_postgresql_flexible_server" "postgresql" {
  name                   = "${var.name}-postgresql"
  resource_group_name    = var.resourcegroup
  location               = var.location
  version                = var.dbversion
  delegated_subnet_id    = var.subnetid
  private_dns_zone_id    = azurerm_private_dns_zone.postgres-pvt-dns.id
  administrator_login    = var.adminusername
  administrator_password = var.adminpassword
  #zone                   = var.zone
  backup_retention_days  = "7"
  public_network_access_enabled = false

  storage_mb = var.storagesize

  sku_name   = var.sku_name
  depends_on = [azurerm_private_dns_zone_virtual_network_link.dns-link]
  tags = var.tags
}

resource "azurerm_private_dns_zone" "postgres-pvt-dns" {
  name                = "${var.name}.postgres.database.azure.com"
  resource_group_name = var.resourcegroup
}

resource "azurerm_private_dns_zone_virtual_network_link" "dns-link" {
  name                  = "${var.name}-postgresql-dns-link"
  private_dns_zone_name = azurerm_private_dns_zone.postgres-pvt-dns.name
  virtual_network_id    = var.vnetid
  resource_group_name   = var.resourcegroup
  tags = var.tags
}
