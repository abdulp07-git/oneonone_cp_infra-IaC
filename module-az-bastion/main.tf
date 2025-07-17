resource "azurerm_bastion_host" "bastion" {
  name                = "${var.name}-host"
  location            = var.location
  resource_group_name = var.resourcegroup
  sku                 = var.sku
  copy_paste_enabled  = true
  file_copy_enabled   = true
  tunneling_enabled   = true

  ip_configuration {
    name                 = "${var.name}-ip-config"
    subnet_id            = var.bastion_subnetid
    public_ip_address_id = var.publicip
  }

  tags = var.tags
}
