module "spoke_rg" {
    source             = "./module-az-resource-group"
    name               = "jc-${local.env}-spoke-rg"
    location           = var.location
    tags               = local.common_tags
}

module "hub_rg" {
    source             = "./module-az-resource-group"
    name               = "jc-${local.env}-hub-rg"
    location           = var.location
    tags               = local.common_tags
}

# Network Componenets Starts here
module "spoke_vnet" {
    source             = "./module-az-virtual-network"
    name               = "jc-${local.env}-spoke-vnet"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    cidr               = var.spoke_cird_map[local.env]["vnetcidr"]
    tags               = local.common_tags
}

module "spoke_subnet" {
    name               = "jc-${local.env}-spoke"
    source             = "./module-az-subnet"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    vnetname           = module.spoke_vnet.name
    subnet_map         = var.spoke_cird_map[local.env]["subnet"]
    tags               = local.common_tags
}

module "spoke_fw_public_ip" {
    source             = "./module-az-public-ip"
    name               = "jc-${local.env}-spoke-fw-public-ip"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    tags               = local.common_tags
}

module "spoke_firewall" {
    source             = "./module-az-network-firewall"
    name               = "jc-${local.env}-spoke-firewall"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    sku                = "AZFW_VNet"
    sku_tier           = "Standard"
    subnet             = module.spoke_subnet.subnet_out["AzureFirewallSubnet"].id
    publicip           = module.spoke_fw_public_ip.id
    tags               = local.common_tags
}

module "spoke_firewall_rule" {
    source             = "./module-firewall-rule"
    resourcegroup      = module.spoke_rg.name
    fwname             = module.spoke_firewall.name
    region             = var.location
    source_subnet      = var.spoke_cird_map[local.env]["vnetcidr"]
}

module "spoke_route_table" {
    source             = "./module-az-route-table"
    name               = "jc-${local.env}-spoke-route-table"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    fwpublicip         = "${module.spoke_fw_public_ip.ip}/32"
    fwprivateip        = module.spoke_firewall.privateip
    subnetid           = module.spoke_subnet.subnet_out["aks-subnet"].id
    tags               = local.common_tags
}

module "spoke_aks" {
    source             = "./module-az-aks"
    name               = "jc-${local.env}-spoke-aks"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    vmsize             = "Standard_D2s_v3"
    min_node_count     = 1
    max_node_count     = 3
    aksversion         = "1.32.4"
    sku                = "Standard"
    subnetid           = module.spoke_subnet.subnet_out["aks-subnet"].id
    aks_svc_cidr       = var.spoke_cird_map[local.env]["aks_svc_cidr"]
    aks_svc_dns_ip     = var.spoke_cird_map[local.env]["aks_svc_dns_ip"]
    tags               = local.common_tags
    depends_on         = [ module.spoke_route_table, module.spoke_firewall_rule ]
}

module "hub_vnet" {
    source             = "./module-az-virtual-network"
    name               = "jc-${local.env}-hub-vnet"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    cidr               = var.hub_cird_map[local.env]["vnetcidr"]
    tags               = local.common_tags
}

module "hub_subnet" {
    name               = "jc-${local.env}-hub"
    source             = "./module-az-subnet"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    vnetname           = module.hub_vnet.name
    subnet_map         = var.hub_cird_map[local.env]["subnet"]
    tags               = local.common_tags
}

module "hub_spoke_peering" {
    source                       = "./module-az-peering"
    name                         = "jc-${local.env}-hub-spoke-peering"
    location                     = var.location
    resourcegroup                = module.hub_rg.name
    vnetname                     = module.hub_vnet.name
    remotevnetid                 = module.spoke_vnet.id
    allow_virtual_network_access = true
    allow_forwarded_traffic      = true
    allow_gateway_transit        = true
    use_remote_gateways          = false
}

module "spoke_hub_peering" {
    source                       = "./module-az-peering"
    name                         = "jc-${local.env}-spoke-hub-peering"
    location                     = var.location
    resourcegroup                = module.spoke_rg.name
    vnetname                     = module.spoke_vnet.name
    remotevnetid                 = module.hub_vnet.id
    allow_virtual_network_access = true
    allow_forwarded_traffic      = false
    allow_gateway_transit        = false
    use_remote_gateways          = false
}

module "hub_bastion_public_ip" {
    source             = "./module-az-public-ip"
    name               = "jc-${local.env}-hub-bastion-public-ip"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    tags               = local.common_tags
}

module "hub_bastion_host" {
    source             = "./module-az-bastion"
    name               = "jc-${local.env}-bastion"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    bastion_subnetid   = module.hub_subnet.subnet_out["AzureBastionSubnet"].id
    publicip           = module.hub_bastion_public_ip.id
    tags               = local.common_tags
}

module "hub_bastion_vm" {
    source             = "./module-az-virtual-machine"
    name               = "jc-${local.env}-bastion-vm"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    vm_size            = "Standard_F2"
    disk_type          = "Standard_LRS"
    source_image_id    = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.Compute/images/jc-bastion-vm-template"
    vm_subnetid        = module.hub_subnet.subnet_out["vm-subnet"].id
    tags               = local.common_tags   
}

module "hub_acr" {
    source             = "./module-az-acr"
    name               = "jcapp${local.env}"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    tags               = local.common_tags
}

module "aks_hub_dns_link" {
    source             = "./module-az-dns-zone-link"
    name               = "jc-${local.env}-aks-hub"
    location           = var.location
    resourcegroup      = module.spoke_aks.noderg
    dnszonename        = module.spoke_aks.dnszonename
    remotevnetid       = module.hub_vnet.id
    tags               = local.common_tags
}

/**
module "iam" {
    source             = "./module-az-iam"
    name               = "jc-${local.env}"
    acr_id             = module.hub_acr.acr_id
    acr_readers        = [module.spoke_aks.principal_id,]
    aks_id             = module.spoke_aks.aks_id
    aks_admins         = [module.hub_bastion_vm.principal_id,]
}
*/