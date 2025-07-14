module "spoke_rg" {
    source             = "../module-az-resource-group"
    name               = "jc-${local.env}-spoke-rg"
    location           = var.location
    tags               = local.common_tags
}

module "spoke_vnet" {
    source             = "../module-az-virtual-network"
    name               = "jc-${local.env}-spoke-vnet"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    cidr               = var.spoke_cird_map[local.env]["vnetcidr"]
    tags               = local.common_tags
}

module "spoke_subnet" {
    name               = "jc-${local.env}-spoke"
    source             = "../module-az-subnet"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    vnetname           = module.spoke_vnet.name
    subnet_map         = var.spoke_cird_map[local.env]["subnet"]
    tags               = local.common_tags
}

/**

module "spoke_fw_public_ip" {
    source             = "../module-az-public-ip"
    name               = "jc-${local.env}-spoke-fw-public-ip"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    tags               = local.common_tags
}

module "spoke_firewall" {
    source             = "../module-az-network-firewall"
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
    source             = "../module-firewall-rule"
    resourcegroup      = module.spoke_rg.name
    fwname             = module.spoke_firewall.name
    region             = var.location
    source_subnet      = [var.spoke_cird_map[local.env]["subnet"]["aks-subnet"]["cidr_block"],]
}


module "spoke_route_table" {
    source             = "../module-az-route-table"
    name               = "jc-${local.env}-spoke-route-table"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    fwpublicip         = "${module.spoke_fw_public_ip.ip}/32"
    fwprivateip        = module.spoke_firewall.privateip
    subnetid           = module.spoke_subnet.subnet_out["aks-subnet"].id
    tags               = local.common_tags
}
*/

module "spoke_aks" {
    source             = "../module-az-aks"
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
    #depends_on         = [ module.spoke_route_table, module.spoke_firewall_rule ]
}

module "postgres_db_username" {
    source      = "../module-keyvault-data"
    secret_name = "${local.env}-db-admin-user"
    keyvault_id = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
}

module "postgres_db_password" {
    source      = "../module-keyvault-data"
    secret_name = "${local.env}-db-admin-password"
    keyvault_id = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
}

module "spoke_postgres_db" {
    source             = "../module-az-postgres-db"
    name               = "jc-${local.env}-app"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    dbversion          = "14"
    sku_name           = "GP_Standard_D4s_v3"
    subnetid           = module.spoke_subnet.subnet_out["db-subnet"].id
    vnetid             = module.spoke_vnet.id
    storagesize        = "32768"
    zone               = "2"
    adminusername      = module.postgres_db_username.value
    adminpassword      = module.postgres_db_password.value
    tags               = local.common_tags
}

module "spoke_rabbitmq_vm" {
    source             = "../module-az-virtual-machine"
    name               = "jc-${local.env}-rabbitmq-vm"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    vm_size            = "Standard_F2"
    disk_type          = "Standard_LRS"
    vm-username        = "adminuser"
    vm_subnetid        = module.spoke_subnet.subnet_out["shared-subnet"].id
    tags               = local.common_tags
    imageid            = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.Compute/images/jc-common-vm-image-20250710.5"
}

module "spoke_mongodb_vm" {
    source             = "../module-az-virtual-machine"
    name               = "jc-${local.env}-mongodb-vm"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    vm_size            = "Standard_F2"
    disk_type          = "Standard_LRS"
    vm-username        = "adminuser"
    vm_subnetid        = module.spoke_subnet.subnet_out["shared-subnet"].id
    tags               = local.common_tags
    imageid            = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.Compute/images/jc-common-vm-image-20250710.5"
}