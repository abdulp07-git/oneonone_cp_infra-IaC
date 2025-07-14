resource "azurerm_public_ip" "publicip" {
  name                = var.name
  resource_group_name = var.resourcegroup
  location            = var.location
  allocation_method   = "Static"
  sku                 = var.sku
  sku_tier            = var.sku_tier
  zones               = var.zone
  tags = var.tags
}