data "azurerm_image" "image" {
  name                = var.imagename
  resource_group_name = var.resourcegroup
}
resource "azurerm_linux_virtual_machine_scale_set" "vmss" {
  name                = var.name
  resource_group_name = var.resourcegroup
  location            = var.location
  sku                 = var.sku
  instances           = var.instance_count
  admin_username      = "adminuser"
  admin_password      = "Enfin@1234#"
  overprovision       = false
  upgrade_mode        = "Manual"
  single_placement_group          = false
  platform_fault_domain_count     = 1
  disable_password_authentication = false

  source_image_id = data.azurerm_image.image.id

 identity {
    type    = "SystemAssigned"
  }

  os_disk {
    storage_account_type = "Standard_LRS"
    caching              = "ReadWrite"
  }

  network_interface {
    name    = "${var.name}-nic"
    primary = true

  ip_configuration {
      name      = "internal"
      primary   = true
      subnet_id = var.subnetid
    }
  }
  tags = var.tags
}