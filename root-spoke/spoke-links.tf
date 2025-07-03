module "postgres_hub_dns_link" {
    source             = "../module-az-dns-zone-link"
    name               = "jc-${local.env}-postgres-hub"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    dnszonename        = module.spoke_postgres_db.postgres-pvt-dns
    vnetid             = local.hub_config.hubvnetid
    tags               = local.common_tags
}


module "hub_spoke_peering" {
    source                       = "../module-az-peering"
    name                         = "jc-${local.env}-hub-spoke-peering"
    location                     = var.location
    resourcegroup                = local.hub_config.hubrgname
    vnetname                     = local.hub_config.hubvnetname
    remotevnetid                 = module.spoke_vnet.id
    allow_virtual_network_access = true
    allow_forwarded_traffic      = true
    allow_gateway_transit        = true
    use_remote_gateways          = false
}

module "spoke_hub_peering" {
    source                       = "../module-az-peering"
    name                         = "jc-${local.env}-spoke-hub-peering"
    location                     = var.location
    resourcegroup                = module.spoke_rg.name
    vnetname                     = module.spoke_vnet.name
    remotevnetid                 = local.hub_config.hubvnetid
    allow_virtual_network_access = true
    allow_forwarded_traffic      = false
    allow_gateway_transit        = false
    use_remote_gateways          = false
}


module "aks_hub_dns_link" {
    source             = "../module-az-dns-zone-link"
    name               = "jc-${local.env}-aks-hub"
    location           = var.location
    resourcegroup      = module.spoke_aks.noderg
    dnszonename        = module.spoke_aks.dnszonename
    vnetid             = local.hub_config.hubvnetid
    tags               = local.common_tags
}

module "aks_dns_link" {
    source             = "../module-az-dns-zone-link"
    name               = "jc-${local.env}-aks"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    dnszonename        = module.spoke_aks_dns_zone.name
    vnetid             = local.hub_config.hubvnetid
    tags               = local.common_tags
}