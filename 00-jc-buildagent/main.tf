
# Setup vnet for build agent
module "buildagent_vnet" {
    source             = "./module-az-virtual-network"
    name               = "jc-buildagent-vmss-vnet"
    location           = var.location
    resourcegroup      = var.rg
    cidr               = var.vmss_cird_map["vnetcidr"]
    tags               = local.common_tags
}

# Setup subnet for build agent
module "buildagent_subnet" {
    name               = "jc-buildagent-vmss-subnet"
    source             = "./module-az-subnet"
    location           = var.location
    resourcegroup      = var.rg
    vnetname           = module.buildagent_vnet.name
    subnet_map         = var.vmss_cird_map["subnet"]
    tags               = local.common_tags
}

# create vmss
module "buildagent_vmss" {
    source             = "./module-az-vmss"
    name               = "jc-buildagent-vmss"
    location           = var.location
    resourcegroup      = var.rg
    sku                = "Standard_D2as_v5"
    instance_count     = 0
    subnetid           = module.buildagent_subnet.subnet_out["vmss-subnet"].id
    imagename          = var.image
    tags               = local.common_tags
    image_rg           = "jc-infra-common-rg"
}
