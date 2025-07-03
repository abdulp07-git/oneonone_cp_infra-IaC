resource "azurerm_private_dns_zone" "dnszone" {
  name                = var.name
  resource_group_name = var.resourcegroup
  tags = var.tags
}