
resource "azurerm_private_dns_zone_virtual_network_link" "aks" {
  name                  = "${var.name}-dns-link"
  resource_group_name   = var.resourcegroup
  private_dns_zone_name = var.dnszonename
  virtual_network_id    = var.remotevnetid

  tags = var.tags
}
