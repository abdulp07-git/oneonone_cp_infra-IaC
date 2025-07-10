resource "azurerm_network_interface" "nic" {
  name                = "${var.name}-nic"
  location            = var.location
  resource_group_name = var.resourcegroup

  ip_configuration {
    name                          = "${var.name}-ip-internal"
    subnet_id                     = var.vm_subnetid
    private_ip_address_allocation = "Dynamic"
  }

  tags = var.tags
}

resource "tls_private_key" "rsa-key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "azurerm_linux_virtual_machine" "vm" {
  name                = var.name
  resource_group_name = var.resourcegroup
  location            = var.location
  size                = var.vm_size
  admin_username      = var.vm-username
  disable_password_authentication = true

  admin_ssh_key {
    username   = var.vm-username
    public_key = tls_private_key.rsa-key.public_key_openssh
  }

  network_interface_ids = [
    azurerm_network_interface.nic.id,
  ]

  identity {
     type         = "SystemAssigned"
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = var.disk_type
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts"
    version   = "latest"
  }

  tags = var.tags
}