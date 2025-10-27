
# ============================================
# Private DNS Zone Virtual Network Link
# ============================================
# Links a private DNS zone to a virtual network,
# enabling resources in the VNet to resolve
# DNS names in the private zone
# ============================================
resource "azurerm_private_dns_zone_virtual_network_link" "aks" {
  name                  = "${var.name}-dns-link"
  resource_group_name   = var.resourcegroup
  private_dns_zone_name = var.dnszonename
  virtual_network_id    = var.vnetid

  tags = var.tags
}
