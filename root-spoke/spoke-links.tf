
# Link postgres DNS zone with hub vnet. So bastion VM can communicate with postgres
module "postgres_hub_dns_link" {
    source             = "../module-az-dns-zone-link"
    name               = "jc-${local.env}-postgres-hub"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    dnszonename        = module.spoke_postgres_db.postgres-pvt-dns
    vnetid             = local.hub_config.hubvnetid
    tags               = local.common_tags
}


# Hub spoke peering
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

# Spoke hub peering
module "spoke_hub_peering" {
    source                       = "../module-az-peering"
    name                         = "jc-${local.env}-spoke-hub-peering"
    location                     = var.location
    resourcegroup                = module.spoke_rg.name
    vnetname                     = module.spoke_vnet.name
    remotevnetid                 = local.hub_config.hubvnetid
    allow_virtual_network_access = true
    allow_forwarded_traffic      = true
    allow_gateway_transit        = true
    use_remote_gateways          = true
}

# Spoke peering with the vnet in "Common rg"
module "spoke_common_peering" {
    source                       = "../module-az-peering"
    name                         = "jc-${local.env}-spoke-common-peering"
    location                     = var.location
    resourcegroup                = module.spoke_rg.name
    vnetname                     = module.spoke_vnet.name
    remotevnetid                 = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.Network/virtualNetworks/jc-common-vnet"
    allow_virtual_network_access = true
    allow_forwarded_traffic      = true
    allow_gateway_transit        = false
    use_remote_gateways          = false
}

# Spoke peering with vnet in "Common rg"
module "common_spoke_peering" {
    source                       = "../module-az-peering"
    name                         = "jc-${local.env}-common-spoke-peering"
    location                     = var.location
    resourcegroup                = "jc-infra-common-rg"
    vnetname                     = "jc-common-vnet"
    remotevnetid                 = module.spoke_vnet.id
    allow_virtual_network_access = true
    allow_forwarded_traffic      = true
    allow_gateway_transit        = false
    use_remote_gateways          = false
}

# AKD dns linking with vnet in "common rg". This used for AKS authentication with 
# hashicorp vault using sidecar method. This method is not active now
module "aks_common_dns_link" {
    source             = "../module-az-dns-zone-link"
    name               = "jc-${local.env}-aks-common"
    location           = var.location
    resourcegroup      = module.spoke_aks.noderg
    dnszonename        = module.spoke_aks.dnszonename
    vnetid             = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.Network/virtualNetworks/jc-common-vnet"
    tags               = local.common_tags
}

# Peering VMSS network with spoke vnet

module "vmss_spoke_peering" {
    source                       = "../module-az-peering"
    name                         = "jc-${local.env}-vmss-spoke-peering"
    location                     = var.location
    resourcegroup                = "jc-buildagent-rg"
    vnetname                     = "jc-buildagent-vmss-vnet"
    remotevnetid                 = module.spoke_vnet.id
    allow_virtual_network_access = true
    allow_forwarded_traffic      = true
    allow_gateway_transit        = true
    use_remote_gateways          = false
}

# Peering VMSS network with spoke vnet
module "spoke_vmss_peering" {
    source                       = "../module-az-peering"
    name                         = "jc-${local.env}-spoke-vmss-peering"
    location                     = var.location
    resourcegroup                = module.spoke_rg.name
    vnetname                     = module.spoke_vnet.name
    remotevnetid                 = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-buildagent-rg/providers/Microsoft.Network/virtualNetworks/jc-buildagent-vmss-vnet"
    allow_virtual_network_access = true
    allow_forwarded_traffic      = false
    allow_gateway_transit        = false
    use_remote_gateways          = false
}


# Link AKS DNS with hub vnet. So the AKS can be resolved from hub vnet
module "aks_hub_dns_link" {
    source             = "../module-az-dns-zone-link"
    name               = "jc-${local.env}-aks-hub"
    location           = var.location
    resourcegroup      = module.spoke_aks.noderg
    dnszonename        = module.spoke_aks.dnszonename
    vnetid             = local.hub_config.hubvnetid
    tags               = local.common_tags
}

# Link AKS DNS with vmss. So the build agent can communicate with AKS
module "vmss_aks_dns_link" {
    source             = "../module-az-dns-zone-link"
    name               = "jc-${local.env}-vmss-aks"
    location           = var.location
    resourcegroup      = module.spoke_aks.noderg
    dnszonename        = module.spoke_aks.dnszonename
    vnetid             = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-buildagent-rg/providers/Microsoft.Network/virtualNetworks/jc-buildagent-vmss-vnet"
    tags               = local.common_tags
}


# VMSS Vnet link with postgres DNS zone for DbOps
module "vmss_postgres_dns_link" {
    source             = "../module-az-dns-zone-link"
    name               = "jc-${local.env}-vmss-postgres"
    location           = var.location
    resourcegroup      = module.spoke_aks.noderg
    dnszonename        = module.spoke_postgres_db.postgres-pvt-dns
    vnetid             = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-buildagent-rg/providers/Microsoft.Network/virtualNetworks/jc-buildagent-vmss-vnet"
    tags               = local.common_tags
}

# private DNS for storage account created in hub linking with spoke vnet.
module "blob_hub_dns_to_spoke_link" {
    source             = "../module-az-dns-zone-link"
    name               = "jc-${local.env}-blob-hub-to-spoke"
    location           = var.location
    resourcegroup      = local.hub_config.hubrgname
    dnszonename        = "privatelink.blob.core.windows.net"
    vnetid             = module.spoke_vnet.id
    tags               = local.common_tags
}

