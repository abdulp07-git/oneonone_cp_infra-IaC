
resource "azurerm_public_ip" "public_ip" {
  count               = var.enable_public_ip ? 1 : 0
  name                = "${var.name}-public-ip"
  location            = var.location
  resource_group_name = var.resourcegroup
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.tags
}


resource "azurerm_network_interface" "nic" {
  name                = "${var.name}-nic"
  location            = var.location
  resource_group_name = var.resourcegroup

  ip_configuration {
    name                          = "${var.name}-ip-internal"
    subnet_id                     = var.vm_subnetid
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = var.enable_public_ip ? azurerm_public_ip.public_ip[0].id : null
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

  source_image_id = var.imageid
  tags = var.tags
}