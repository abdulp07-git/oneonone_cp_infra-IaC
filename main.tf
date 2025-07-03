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
    source_subnet      = [var.spoke_cird_map[local.env]["subnet"]["aks-subnet"]["cidr_block"],]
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

module "postgres_db_username" {
    source      = "./module-keyvault-data"
    secret_name = "psql-username"
    keyvault_id = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.KeyVault/vaults/jc-tf-keyvault"
}

module "postgres_db_password" {
    source      = "./module-keyvault-data"
    secret_name = "psql-password"
    keyvault_id = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.KeyVault/vaults/jc-tf-keyvault"
}

module "spoke_postgres_db" {
    source             = "./module-az-postgres-db"
    name               = "jc-app-${local.env}"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    dbversion          = "14"
    sku_name           = "GP_Standard_D4s_v3"
    subnetid           = module.spoke_subnet.subnet_out["db-subnet"].id
    vnetid             = module.spoke_vnet.id
    storagesize        = "32768"
    zone               = ""
    adminusername      = module.postgres_db_username.value
    adminpassword      = module.postgres_db_password.value
    tags               = local.common_tags
}


module "postgres_hub_dns_link" {
    source             = "./module-az-dns-zone-link"
    name               = "jc-${local.env}-postgres-hub"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    dnszonename        = module.spoke_postgres_db.postgres-pvt-dns
    remotevnetid       = module.hub_vnet.id
    tags               = local.common_tags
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

module "vm-username" {
    source      = "./module-keyvault-data"
    secret_name = "vm-username"
    keyvault_id = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.KeyVault/vaults/jc-tf-keyvault"
}

module "vm-password" {
    source      = "./module-keyvault-data"
    secret_name = "vm-password"
    keyvault_id = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.KeyVault/vaults/jc-tf-keyvault"
}

module "hub_bastion_vm" {
    source             = "./module-az-virtual-machine"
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

module "spoke_aks_acr_pull_role" {
    source             = "./module-az-role-assignment"
    scope_id           = module.hub_acr.acr_id
    object_id          = module.spoke_aks.kubelet-identity
    role               = "AcrPull"
}


module "spoke_aks_network_contributor" {
    source             = "./module-az-role-assignment"
    scope_id           = module.spoke_subnet.subnet_out["aks-subnet"].id
    object_id          = module.spoke_aks.principal_id
    role               = "Network Contributor"
}

module "vm_aks_admin_role" {
    source             = "./module-az-role-assignment"
    scope_id           = module.spoke_aks.aks_id
    object_id          = module.hub_bastion_vm.principal_id
    role               = "Azure Kubernetes Service Cluster Admin Role"
}

module "hub_apim" {
  source                = "./module-az-apim"
  name                  = "jc-${local.env}"
  location              = var.location
  resourcegroup         = module.hub_rg.name
  domain-name           = "admin.intodepth.in"
  cert_data             = filebase64("${path.cwd}/cert.pfx")
  cert_password         = module.cert_password.value
  apim-subnet           = module.hub_subnet.subnet_out["apim-subnet"].id
  publisher-name        = "jc"
  publisher-email       = "jc@jaspercolin.com"
  apim-sku              = "Developer_1"
  tags                  = local.common_tags
}

module "hub-api" {
  source                = "./module-az-api"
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
  source                = "./module-az-api-operation"
  apim-name             = module.hub_apim.apim-name
  api-name              = module.hub-api.api-name
  resourcegroup         = module.hub_rg.name
  api_operations        = var.api_operations
  depends_on            = [ module.hub-api ]
}

module "hub-api-policy" {
  source                = "./module-az-api-operation-policy"
  apim-name             = module.hub_apim.apim-name
  api-name              = module.hub-api.api-name
  resourcegroup         = module.hub_rg.name
  api_operations        = var.api_operations
  depends_on            = [ module.hub-api-operation ]
}

module "hub_appgw_public_ip" {
    source             = "./module-az-public-ip"
    name               = "jc-${local.env}-hub-appgw-public-ip"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    tags               = local.common_tags
}

module "cert_password" {
    source      = "./module-keyvault-data"
    secret_name = "ssl-password"
    keyvault_id = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.KeyVault/vaults/jc-tf-keyvault"
}

module "hub_app_gw" {
    source             = "./module-az-application-gateway"
    name               = "jc-${local.env}"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku_tier           = "Standard_v2"
    capacity           = 2
    apgw_subnet        = module.hub_subnet.subnet_out["apgw-subnet"].id
    appgw_publicip     = module.hub_appgw_public_ip.id
    backendfqdns       = module.hub_apim.apim-pvt-ip
    http_host_names    = ["admin.intodepth.in"]
    probepath          = "/api/trial-and-demo/v1/health"
    probedomain        = "admin.intodepth.in"
    priority           = 1
    cert_data          = filebase64("${path.cwd}/cert.pfx")
    cert_password      = module.cert_password.value
}

# site to site VPN starts

module "vpn_gwy_pip" {
    source             = "./module-az-public-ip"
    name               = "jc-${local.env}-vpn-gwy-pip"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    tags               = local.common_tags
}

module virtual_network_gwy {
    source             = "./module-az-virtual-network-gwy"
    name               = "jc-${local.env}-vnetgwy"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    gwysubnet          = module.hub_subnet.subnet_out["GatewaySubnet"].id
    vpn_gwy_pip        = module.vpn_gwy_pip.id
}

module "local_network_gwy" {
   source              = "./module-az-local-network-gwy"
   name                = "jc-${local.env}-localnetgwy"
   location            = var.location
   resourcegroup       = module.hub_rg.name
   onprem-pip          = "103.107.143.235"
   onprem-cidr         = ["192.168.1.0/24"]
}

module "shared-key" {
    source             = "./module-keyvault-data"
    secret_name        = "shared-key"
    keyvault_id        = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.KeyVault/vaults/jc-tf-keyvault"
}

module "s2s" {
source                 = "./module-az-s2s"
name                   = "jc-${local.env}-s2s"
location               = var.location
resourcegroup          = module.hub_rg.name
vpn-gwy                = module.virtual_network_gwy.id
local-gwy              = module.local_network_gwy.id
shared-key             = module.shared-key.value
}


