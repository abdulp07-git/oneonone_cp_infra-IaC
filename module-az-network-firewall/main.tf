resource "azurerm_firewall" "firewall" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resourcegroup
  sku_name            = var.sku
  sku_tier            = var.sku_tier
  dns_proxy_enabled   = true

  ip_configuration {
    name                 = "fw-ip-config"
    subnet_id            = var.subnet
    public_ip_address_id = var.publicip
  }

    management_ip_configuration {
    name                  = "fw-mgmt-ip-config"
    subnet_id             = var.mngmnt_subnet
    public_ip_address_id  = var.mngmnt_pip
  }

  tags = var.tags
}