module "hub_rg" {
    source             = "../module-az-resource-group"
    name               = "jc-${local.env}-rg"
    location           = var.location
    tags               = local.common_tags
}

module "hub_vnet" {
    source             = "../module-az-virtual-network"
    name               = "jc-${local.env}-vnet"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    cidr               = var.hub_cird_map[local.env]["vnetcidr"]
    tags               = local.common_tags
}

module "hub_subnet" {
    name               = "jc-${local.env}"
    source             = "../module-az-subnet"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    vnetname           = module.hub_vnet.name
    subnet_map         = var.hub_cird_map[local.env]["subnet"]
    tags               = local.common_tags
}

module "hub_bastion_public_ip" {
    source             = "../module-az-public-ip"
    name               = "jc-${local.env}-bastion-public-ip"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    tags               = local.common_tags
}

module "hub_bastion_host" {
    source             = "../module-az-bastion"
    name               = "jc-${local.env}-bastion"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    bastion_subnetid   = module.hub_subnet.subnet_out["AzureBastionSubnet"].id
    publicip           = module.hub_bastion_public_ip.id
    tags               = local.common_tags
}

module "vm-username" {
    source      = "../module-keyvault-data"
    secret_name = "vm-username"
    keyvault_id = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.KeyVault/vaults/jc-tf-keyvault"
}

module "vm-password" {
    source      = "../module-keyvault-data"
    secret_name = "vm-password"
    keyvault_id = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.KeyVault/vaults/jc-tf-keyvault"
}

module "hub_bastion_vm" {
    source             = "../module-az-virtual-machine"
    name               = "jc-${local.env}-bastion-vm"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    vm_size            = "Standard_F2"
    disk_type          = "Standard_LRS"
    vm-username        = module.vm-username.value
    vm-password        = module.vm-password.value
    vm_subnetid        = module.hub_subnet.subnet_out["vm-subnet"].id
    tags               = local.common_tags
}

module "app_acr" {
    source             = "../module-az-acr"
    name               = "jcappacr2025"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    tags               = local.common_tags
}


module "hub_apim" {
  source                = "../module-az-apim"
  name                  = "jc-app-${local.env}-apim"
  location              = var.location
  resourcegroup         = module.hub_rg.name
  domain-name           = [
                            "api-client-dev.enftbazudev.jaspercolin.com", 
                            "api-admin-dev.enftbazudev.jaspercolin.com", 
                            "*-dev.enftbazudev.jaspercolin.com", 
                            "admin-dev.enftbazudev.jaspercolin.com", 
                            "api-client-qa.enftbazudev.jaspercolin.com", 
                            "api-admin-qa.enftbazudev.jaspercolin.com", 
                            "*-qa.enftbazudev.jaspercolin.com", 
                            "admin-qa.enftbazudev.jaspercolin.com",
                            "dev.enftbazudev.jaspercolin.com"
                          ]
  cert_data             = [
                            "STAR-enftbazudev-jaspercolin-com-jul2025.pfx", 
                            "STAR-enftbazudev-jaspercolin-com-jul2025.pfx", 
                            "STAR-enftbazudev-jaspercolin-com-jul2025.pfx",
                            "STAR-enftbazudev-jaspercolin-com-jul2025.pfx", 
                            "STAR-enftbazudev-jaspercolin-com-jul2025.pfx", 
                            "STAR-enftbazudev-jaspercolin-com-jul2025.pfx",
                            "STAR-enftbazudev-jaspercolin-com-jul2025.pfx", 
                            "STAR-enftbazudev-jaspercolin-com-jul2025.pfx",
                            "STAR-enftbazudev-jaspercolin-com-jul2025.pfx"
                          ]
  cert_password         = [
                            module.cert_password.value, 
                            module.cert_password.value, 
                            module.cert_password.value,
                            module.cert_password.value, 
                            module.cert_password.value, 
                            module.cert_password.value,
                            module.cert_password.value, 
                            module.cert_password.value,
                            module.cert_password.value
                          ]
  apim-subnet           = module.hub_subnet.subnet_out["apim-subnet"].id
  publisher-name        = "jc"
  publisher-email       = "jc@jaspercolin.com"
  apim-sku              = "Developer_1"
  tags                  = local.common_tags
  depends_on = [ module.hub_subnet ]
}

module "hub-api" {
  source                = "../module-az-api"
  name                  = "root-api"
  resourcegroup         = module.hub_rg.name
  apim-name             = module.hub_apim.apim-name
  revision              = "1"
  display-name          = "root-api"
  path                  = ""
  protocols             = ["http", "https"]
  depends_on            = [ module.hub_apim ]
}

module "hub-api-operation" {
  source                = "../module-az-api-operation"
  apim-name             = module.hub_apim.apim-name
  api-name              = module.hub-api.api-name
  resourcegroup         = module.hub_rg.name
  api_operations        = var.api_operations
  depends_on            = [ module.hub-api ]
}

module "hub-api-policy" {
  source                = "../module-az-api-operation-policy"
  apim-name             = module.hub_apim.apim-name
  api-name              = module.hub-api.api-name
  resourcegroup         = module.hub_rg.name
  api_operations        = var.api_operations
  depends_on            = [ module.hub-api-operation ]
}

module "hub_appgw_public_ip" {
    source             = "../module-az-public-ip"
    name               = "jc-${local.env}-appgw-public-ip"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    tags               = local.common_tags
}

module "cert_password" {
    source      = "../module-keyvault-data"
    secret_name = "ssl-password"
    keyvault_id = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.KeyVault/vaults/jc-tf-keyvault"
}

module "hub_app_gw" {
    source             = "../module-az-application-gateway"
    name               = "jc-${local.env}"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku_tier           = "Standard_v2"
    capacity           = 2
    apgw_subnet        = module.hub_subnet.subnet_out["apgw-subnet"].id
    appgw_publicip     = module.hub_appgw_public_ip.id
    backendfqdns       = module.hub_apim.apim-pvt-ip
    http_host_names    = [
                            "api-client-dev.enftbazudev.jaspercolin.com", 
                            "api-admin-dev.enftbazudev.jaspercolin.com", 
                            "*-dev.enftbazudev.jaspercolin.com", 
                            "admin-dev.enftbazudev.jaspercolin.com", 
                            "api-client-qa.enftbazudev.jaspercolin.com", 
                            "api-admin-qa.enftbazudev.jaspercolin.com", 
                            "*-qa.enftbazudev.jaspercolin.com", 
                            "admin-qa.enftbazudev.jaspercolin.com",
                            "dev.enftbazudev.jaspercolin.com"
                         ]
    probepath          = "/api/trial-and-demo/v1/health"
    probedomain        = "dev.enftbazudev.jaspercolin.com"
    priority           = 1
    cert_data          = filebase64("../certs/STAR-enftbazudev-jaspercolin-com-jul2025.pfx")
    cert_password      = module.cert_password.value
}

module "local_network_gwy" {
   source              = "../module-az-local-network-gwy"
   name                = "jc-${local.env}-localnetgwy"
   location            = var.location
   resourcegroup       = module.hub_rg.name
   onprem-pip          = "203.115.106.82"
   onprem-cidr         = ["192.168.40.0/24", "192.168.43.0/24"]
}

module "vpn_gwy_pip" {
    source             = "../module-az-public-ip"
    name               = "jc-${local.env}-vpn-gwy-pip"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    tags               = local.common_tags
}

module virtual_network_gwy {
    source             = "../module-az-virtual-network-gwy"
    name               = "jc-${local.env}-vnetgwy"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    gwysubnet          = module.hub_subnet.subnet_out["GatewaySubnet"].id
    vpn_gwy_pip        = module.vpn_gwy_pip.id
}

module "shared-key" {
    source             = "../module-keyvault-data"
    secret_name        = "shared-key"
    keyvault_id        = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.KeyVault/vaults/jc-tf-keyvault"
}

module "s2s" {
source                 = "../module-az-s2s"
name                   = "jc-${local.env}-s2s"
location               = var.location
resourcegroup          = module.hub_rg.name
vpn-gwy                = module.virtual_network_gwy.id
local-gwy              = module.local_network_gwy.id
shared-key             = module.shared-key.value
}