module "hub_rg" {
  source   = "./hub/resource_group"
  hub_rg   = var.hub_rg
  location = var.location
}

module "hub_vnet" {
  source            = "./hub/vnet"
  hub_name_vnet     = var.hub_name_vnet
  location          = var.location
  hub_rg            = module.hub_rg.hub_rg_name
  hub_address_space = ["10.0.0.0/16"]

  subnets = {
    waf-subnet     = { name = "waf-subnet", address_prefix = "10.0.1.0/24" }
    backend-subnet = { name = "backend-subnet", address_prefix = "10.0.2.0/24" }
  }
}


module "app_gateway" {
  source               = "./hub/app_gateway"
  location             = var.location
  resource_group_name  = module.hub_rg.hub_rg_name
  gateway_name         = "app-gateway"
  public_ip_name       = "app-gateway-ip"
  waf_subnet_id        = module.hub_vnet.waf_subnet_id
}


## Client VNet Creation 

module "client_rg" {
  source   = "./client_spoke/resource_group"
  client_rg   = var.client_rg
  location = var.location
}

module "client_vnet" {
  source             = "./client_spoke/vnet"
  client_name_vnet   = var.client_name_vnet
  location           = var.location
  client_rg          = module.client_rg.client_rg_name
  client_address_space = ["10.1.0.0/16"]

  subnets = {
    VM-subnet       = { name = "VM-subnet", address_prefix = "10.1.1.0/24" }
    cluster-subnet  = { name = "cluster-subnet", address_prefix = "10.1.2.0/24" }
  }
}


## Creating Client VNet - VM

#module "client_vm" {
#  source               = "./client_spoke/vm"
#  location             = var.location
#  resource_group_name  = module.client_rg.client_rg_name
#  virtual_network_name = module.client_vnet.client_name_vnet
#  subnet_name          = "VM-subnet"
#  vm_name              = "client-vm"
#  vm_size              = "Standard_B1s"
#  admin_username       = var.client_vm_user
#  admin_password       = var.client_vm_password
#  image_offer          = "0001-com-ubuntu-server-jammy"
#  image_publisher      = "Canonical"
#  image_sku            = "22_04-lts"
#  image_version        = "latest"
#  client_vm_user = var.client_vm_user
#  client_vm_password = var.client_vm_password
#}


## VNet Peering

module "peering_hub_to_client" {
  source = "./vnet_peering/hub_and_client"
  hub_rg = var.hub_rg
  hub_name_vnet = var.hub_name_vnet
  hub_vnet_id = module.hub_vnet.vnet_id
  client_rg = var.client_rg
  client_name_vnet = var.client_name_vnet
  client_vnet_id = module.client_vnet.vnet_id

  
}

## Testing Purpuse creating VM in Hub VNet

module "hub_vm" {
  source               = "./hub/vm"
  location             = var.location
  resource_group_name  = module.hub_rg.hub_rg_name
  virtual_network_name = module.hub_vnet.hub_name_vnet
  subnet_name          = "backend-subnet"  # mentioned directly
  vm_name              = "hub-vm"
  vm_size              = "Standard_B1s"
  admin_username       = var.client_vm_user
  admin_password       = var.client_vm_password
  image_offer          = "0001-com-ubuntu-server-jammy"
  image_publisher      = "Canonical"
  image_sku            = "22_04-lts"
  image_version        = "latest"
  client_vm_user       = var.client_vm_user
  client_vm_password   = var.client_vm_password
}


##Added for reference

data "azurerm_subnet" "backend-subnet" {
  name                 = "backend-subnet"  # Make sure this matches the subnet name from the hub_vnet module
  resource_group_name  = var.hub_rg
  virtual_network_name = module.hub_vnet.hub_name_vnet
}

