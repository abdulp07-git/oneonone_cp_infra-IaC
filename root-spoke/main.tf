# spoke resource group creation

module "spoke_rg" {
    source             = "../module-az-resource-group"
    name               = "jc-${local.env}-spoke-rg"
    location           = var.location
    tags               = local.common_tags
}

# spoke vnet creation
module "spoke_vnet" {
    source             = "../module-az-virtual-network"
    name               = "jc-${local.env}-spoke-vnet"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    cidr               = var.spoke_cird_map[local.env]["vnetcidr"]
    tags               = local.common_tags
}

# spoke subnet creation
module "spoke_subnet" {
    name               = "jc-${local.env}-spoke"
    source             = "../module-az-subnet"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    vnetname           = module.spoke_vnet.name
    subnet_map         = var.spoke_cird_map[local.env]["subnet"]
    tags               = local.common_tags
}


# Storage Account Module Call
module "storage_account" {
  source                      = "../module-az-storage-account"
  storage_account_name        = "jc${local.env}statcstorage82025"
  name                        = "${local.env}"
  location                    = var.location
  resource_group_name         = module.spoke_rg.name
  account_tier                = "Standard"
  account_replication_type    = "LRS"
  account_kind                = "StorageV2"
  access_tier                 = "Hot"
  #container_name              = "jc-${local.env}-static-assets"
  subnet_id                   = module.spoke_subnet.subnet_out["shared-subnet"].id
  private_dns_zone_ids        = [local.hub_config.blob_pvt_dnszone_id]
  allowed_subnet_ids          = [ module.spoke_subnet.subnet_out["aks-subnet"].id ]
  tags                        = local.common_tags
}

# create container in storage account
module "container" {
  source = "../module-az-container"
  name = "jc-${local.env}-static-assets"
  storage-account-id = module.storage_account.storage_account_id
}

# Create origin group, origin and route for AFD using storage account details
module "azure_spoke_frontdoor" {
    source                        = "../module-az-spoke-frontdoor"
    name                          = "${local.env}"
    patterns_to_match             = ["/${local.env}/*"]
    origin_name                   = "jc-${local.env}-storage-origin"
    origin_hostname               = module.storage_account.storage_account_name
    location                      = var.location
    private_link_target_id        = module.storage_account.storage_account_id
    frontdoor_profile_id          = local.hub_config.frontdoor_profile_id
    frontdoor_endpoint_id         = local.hub_config.frontdoor_endpoint_id
    cdn_frontdoor_origin_path     = module.container.name
    frontdoor_sku_name            = "Premium_AzureFrontDoor"
    https_redirect_enabled        = true
    compression_enabled           = true
    tags                          = local.common_tags
}

# Firewall rules for AKS outbound
module "spoke_firewall_rule" {
    source             = "../module-firewall-rule"
    resourcegroup      = "jc-default-hub-rg"
    fwname             = "jc-default-hub-hub-firewall"
    region             = var.location
    priority           = var.spoke_cird_map[local.env]["rule-priority"]
    env                = local.env
    source_subnet      = [var.spoke_cird_map[local.env]["subnet"]["aks-subnet"]["cidr_block"],]
}

# Create UDR for AKS outbound
module "spoke_route_table" {
    source             = "../module-az-route-table"
    name               = "jc-${local.env}-spoke-route-table"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    fwpublicip         = "${local.hub_config.firewallpubip}/32"
    fwprivateip        = local.hub_config.firewallpvtip
    subnetid           = module.spoke_subnet.subnet_out["aks-subnet"].id
    tags               = local.common_tags
}

# Create AKS cluster
module "spoke_aks" {
    source                      = "../module-az-aks"
    name                        = "jc-${local.env}-spoke-aks"
    location                    = var.location
    resourcegroup               = module.spoke_rg.name
    vmsize                      = "Standard_D4as_v5"
    min_node_count              = 1
    max_node_count              = 6
    aksversion                  = "1.32.4"
    sku                         = "Standard"
    subnetid                    = module.spoke_subnet.subnet_out["aks-subnet"].id
    aks_svc_cidr                = var.spoke_cird_map[local.env]["aks_svc_cidr"]
    aks_svc_dns_ip              = var.spoke_cird_map[local.env]["aks_svc_dns_ip"]
    log_analytics_workspace_id  = local.hub_config.log_analytics_workspace_id
    data_collection_rule_id     = local.hub_config.data_collection_rule_id
    tags                        = local.common_tags
}

# Role assignment for Grafana to AKS
module "grafana_cluster_monitoring_reader" {
    source             = "../module-az-role-assignment"
    scope_id           = module.spoke_aks.aks_id
    object_id          = local.hub_config.grafana_monitoring_principle_id
    role               = "Monitoring Reader"
}


# Postgres database username taken from azure key vault
module "postgres_db_username" {
    source      = "../module-keyvault-data"
    secret_name = "${local.env}-db-admin-user"
    keyvault_id = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
}

# Postgres database password taken from azure key vault
module "postgres_db_password" {
    source      = "../module-keyvault-data"
    secret_name = "${local.env}-db-admin-password"
    keyvault_id = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
}

# create postgres server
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

# create virtual machine for RabbitMQ
module "spoke_rabbitmq_vm" {
    source             = "../module-az-virtual-machine"
    name               = "jc-${local.env}-rabbitmq-vm"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    vm_size            = "Standard_B2s"
    disk_type          = "Standard_LRS"
    vm-username        = "adminuser"
    vm_subnetid        = module.spoke_subnet.subnet_out["shared-subnet"].id
    temp_dir           = var.temp_dir
    tags               = local.common_tags
    imageid            = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.Compute/images/jc-common-vm-image-20250710.5"
}

# create virtual machine for MongoDB
module "spoke_mongodb_vm" {
    source             = "../module-az-virtual-machine"
    name               = "jc-${local.env}-mongodb-vm"
    location           = var.location
    resourcegroup      = module.spoke_rg.name
    vm_size            = "Standard_B2s"
    disk_type          = "Standard_LRS"
    vm-username        = "adminuser"
    vm_subnetid        = module.spoke_subnet.subnet_out["shared-subnet"].id
    temp_dir           = var.temp_dir
    tags               = local.common_tags
    imageid            = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.Compute/images/jc-common-vm-image-20250710.5"
}