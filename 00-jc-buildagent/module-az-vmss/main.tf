data "azurerm_image" "image" {
  name                = var.imagename
  resource_group_name = var.image_rg
}

resource "tls_private_key" "rsa-key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "azurerm_linux_virtual_machine_scale_set" "vmss" {
  name                = var.name
  resource_group_name = var.resourcegroup
  location            = var.location
  sku                 = var.sku
  instances           = var.instance_count
  admin_username      = "adminuser"
  overprovision       = false
  upgrade_mode        = "Manual"
  single_placement_group          = false
  platform_fault_domain_count     = 1
  disable_password_authentication = false

  source_image_id = data.azurerm_image.image.id

  admin_ssh_key {
    username   = "adminuser"
    public_key = tls_private_key.rsa-key.public_key_openssh
  }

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