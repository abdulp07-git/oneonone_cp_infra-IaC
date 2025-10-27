# Create hub resource group
module "hub_rg" {
    source             = "../module-az-resource-group"
    name               = "jc-${local.env}-rg"
    location           = var.location
    tags               = local.common_tags
}

# Create Hub Vnet
module "hub_vnet" {
    source             = "../module-az-virtual-network"
    name               = "jc-${local.env}-vnet"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    cidr               = var.hub_cird_map[local.env]["vnetcidr"]
    tags               = local.common_tags
}

# Create hub subnet
module "hub_subnet" {
    name               = "jc-${local.env}"
    source             = "../module-az-subnet"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    vnetname           = module.hub_vnet.name
    subnet_map         = var.hub_cird_map[local.env]["subnet"]
    tags               = local.common_tags
}

# Fetch details of resource group "jc-infra-common-rg"
data "azurerm_resource_group" "common-rg" {
  name = "jc-infra-common-rg"
}

# Create Vnet in "jc-infra-common-rg"
module "common_vnet" {
    source             = "../module-az-virtual-network"
    name               = "jc-common-vnet"
    location           = data.azurerm_resource_group.common-rg.location
    resourcegroup      = data.azurerm_resource_group.common-rg.name
    cidr               = var.common-network["common-vnet"]["vnetcidr"]
    tags               = local.common_tags
}

# create subnet in "jc-infra-common-rg"
module "common_subnet" {
    name               = "jc-common-subnet"
    source             = "../module-az-subnet"
    location           = data.azurerm_resource_group.common-rg.location
    resourcegroup      = data.azurerm_resource_group.common-rg.name
    vnetname           = module.common_vnet.name
    subnet_map         = var.common-network["common-vnet"]["subnet"]
    tags               = local.common_tags
}

# create Sonarcube VM in "jc-infra-common-rg"
module "sonarcube_vm" {
    source             = "../module-az-virtual-machine"
    name               = "jc-sonarcube-vm"
    location           = data.azurerm_resource_group.common-rg.location
    resourcegroup      = data.azurerm_resource_group.common-rg.name
    vm_size            = "Standard_D2a_v4"
    disk_type          = "Standard_LRS"
    vm-username        = "adminuser"
    vm_subnetid        = module.common_subnet.subnet_out["vm-subnet"].id
    enable_public_ip   = true
    temp_dir           = var.temp_dir
    tags               = local.common_tags
    imageid            = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.Compute/images/jc-common-vm-image-20250710.5"
}

# Create public IP for Bastion
module "hub_bastion_public_ip" {
    source             = "../module-az-public-ip"
    name               = "jc-${local.env}-bastion-public-ip"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    zone               = []
    tags               = local.common_tags
}

# Create bastion host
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

# Create management VM (Bastion VM)
module "hub_bastion_vm" {
    source             = "../module-az-virtual-machine"
    name               = "jc-${local.env}-bastion-vm"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    vm_size            = "Standard_D2a_v4"
    disk_type          = "Standard_LRS"
    vm-username        = "adminuser"
    vm_subnetid        = module.hub_subnet.subnet_out["vm-subnet"].id
    temp_dir           = var.temp_dir
    tags               = local.common_tags
    imageid            = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.Compute/images/jc-common-vm-image-20250710.5"
}

# Create Vault VM inside HUB network

# module "hub_hashicorp_vault_vm_2" {
#     source             = "../module-az-virtual-machine"
#     name               = "jc-${local.env}-hashicorp-vault-hub"
#     location           = var.location
#     resourcegroup      = module.hub_rg.name
#     vm_size            = "Standard_D2a_v4"
#     disk_type          = "Standard_LRS"
#     vm-username        = "adminuser"
#     vm_subnetid        = module.common_subnet.subnet_out["vm-subnet"].id
#     enable_public_ip   = true
#     temp_dir           = var.temp_dir
#     tags               = local.common_tags
#     imageid            = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.Compute/images/jc-common-vm-image-20250710.5"
# }

# Role assignment for hashicorp vault VM in hub into Azure key vault for fetching key for unseal
# module "vault_keyvault_crypto_user" {
#     source             = "../module-az-role-assignment"
#     scope_id           = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
#     object_id          = module.hub_hashicorp_vault_vm.principal_id
#     role               = "Key Vault Crypto User"
# }

# # Role assignment for hashicorp vault VM in hub into Azure key vault for fetching key for unseal

# module "vault_keyvault_encrypt_user" {
#     source             = "../module-az-role-assignment"
#     scope_id           = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
#     object_id          = module.hub_hashicorp_vault_vm.principal_id
#     role               = "Key Vault Crypto Service Encryption User"
# }




# Create VM for Hashicorp vault in "jc-infra-common-rg"
module "hub_hashicorp_vault_vm" {
    source             = "../module-az-virtual-machine"
    name               = "jc-${local.env}-vault-vm"
    location           = data.azurerm_resource_group.common-rg.location
    resourcegroup      = data.azurerm_resource_group.common-rg.name
    vm_size            = "Standard_D2a_v4"
    disk_type          = "Standard_LRS"
    vm-username        = "adminuser"
    vm_subnetid        = module.common_subnet.subnet_out["vm-subnet"].id
    enable_public_ip   = true
    temp_dir           = var.temp_dir
    tags               = local.common_tags
    imageid            = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.Compute/images/jc-common-vm-image-20250710.5"
}

# Create common ACR
module "app_acr" {
    source             = "../module-az-acr"
    name               = "jcapp2025"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    tags               = local.common_tags
}

# Create identity for APIM
module "apim_identity" {
    source = "../module-az-useridentity"
    name = "apim"
    location = var.location
    resourcegroup = module.hub_rg.name
}

# Role assignment for APIM identity to read data from the Azure vault
module "apim_keyvault_secret_user" {
    source             = "../module-az-role-assignment"
    scope_id           = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
    object_id          = module.apim_identity.identity-principle-id
    role               = "Key Vault Secrets User"
}

# Role assignment for APIM identity to read data from the Azure vault
module "apim_keyvault_certificates_user" {
    source             = "../module-az-role-assignment"
    scope_id           = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
    object_id          = module.apim_identity.identity-principle-id
    role               = "Key Vault Certificate User"
}

# create identity for application gateway
module "appgwy_identity" {
    source = "../module-az-useridentity"
    name = "appgwy"
    location = var.location
    resourcegroup = module.hub_rg.name
}

# Role assignment for application gateway identity to read data from the Azure vault
module "appgwy_keyvault_secret_user" {
    source             = "../module-az-role-assignment"
    scope_id           = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
    object_id          = module.appgwy_identity.identity-principle-id
    role               = "Key Vault Secrets User"
}

# Role assignment for application gateway identity to read data from the Azure vault
module "appgwy_keyvault_certificates_user" {
    source             = "../module-az-role-assignment"
    scope_id           = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
    object_id          = module.appgwy_identity.identity-principle-id
    role               = "Key Vault Certificate User"
}

# Create APIM for API management
module "hub_apim" {
  source                = "../module-az-apim"
  name                  = "jc-${local.env}-apimanager"
  location              = var.location
  resourcegroup         = module.hub_rg.name
  identity              = module.apim_identity.identity-id
  domain-name           = [
                            "*.enftbazudev.jaspercolin.com",
                            "api-client-dev.enftbazudev.jaspercolin.com",
                            "api-admin-dev.enftbazudev.jaspercolin.com",
                            "admin-dev.enftbazudev.jaspercolin.com",
                            "grafana-dev.enftbazudev.jaspercolin.com",
                            "conference-tool-dev.enftbazudev.jaspercolin.com",
                            "api-client-uat.enftbazudev.jaspercolin.com",
                            "api-admin-uat.enftbazudev.jaspercolin.com",
                            "admin-uat.enftbazudev.jaspercolin.com",
                            "conference-tool-uat.enftbazudev.jaspercolin.com"
                          ]

  cert_data             = [
                            module.enftbazudev_cert.secret_id,
                            module.enftbazudev_cert.secret_id,
                            module.enftbazudev_cert.secret_id,
                            module.enftbazudev_cert.secret_id,
                            module.enftbazudev_cert.secret_id,
                            module.enftbazudev_cert.secret_id,
                            module.enftbazudev_cert.secret_id,
                            module.enftbazudev_cert.secret_id,
                            module.enftbazudev_cert.secret_id,
                            module.enftbazudev_cert.secret_id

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

# create API 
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


# create Websocket API for Dev

module "websocket-api-dev" {
  source                = "../module-az-api-websocket"
  name                  = "websocket-api-dev"
  resourcegroup         = module.hub_rg.name
  apim-name             = module.hub_apim.apim-name
  display-name          = "websocket-api-dev"
  path                  = "ws-dev"
  service_url           = "ws://10.56.16.34"
#   policy_file           = "websocket.xml"
  depends_on            = [module.hub_apim]
}

module "websocket-api-uat" {
  source                = "../module-az-api-websocket"
  name                  = "websocket-api-uat"
  resourcegroup         = module.hub_rg.name
  apim-name             = module.hub_apim.apim-name
  display-name          = "websocket-api-uat"
  path                  = "ws-uat"
  service_url           = "ws://10.57.16.34"
#   policy_file           = "websocket.xml"
  depends_on            = [module.hub_apim]
}

# create API operations
module "hub-api-operation" {
  source                = "../module-az-api-operation"
  apim-name             = module.hub_apim.apim-name
  api-name              = module.hub-api.api-name
  resourcegroup         = module.hub_rg.name
  api_operations        = var.api_operations
  depends_on            = [ module.hub-api ]
}

# Assign policy for operations
module "hub-api-policy" {
  source                = "../module-az-api-operation-policy"
  apim-name             = module.hub_apim.apim-name
  api-name              = module.hub-api.api-name
  resourcegroup         = module.hub_rg.name
  api_operations        = var.api_operations
  depends_on            = [ module.hub-api-operation ]
}

# Public IP for application gateway
module "hub_appgw_public_ip" {
    source             = "../module-az-public-ip"
    name               = "jc-${local.env}-appgw-public-ip"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    zone               = [1, 2, 3]
    tags               = local.common_tags
}


# get cert password from key vault 
module "cert_password" {
    source      = "../module-keyvault-data"
    secret_name = "ssl-password"
    keyvault_id = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
}

# get certificate from azure key vault
module "enftbazudev_cert" {
    source      = "../module-keyvault-cert"
    cert_name   = "STAR-enftbazudev"
    vault_id    = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
}


# Create application gateway
module "hub_app_gw" {
    source             = "../module-az-application-gateway"
    name               = "jc-${local.env}"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    identity           = module.appgwy_identity.identity-id
    sku_tier           = "WAF_v2"
    capacity           = 2
    apgw_subnet        = module.hub_subnet.subnet_out["apgw-subnet"].id
    appgw_publicip     = module.hub_appgw_public_ip.id
    backendfqdns       = module.hub_apim.apim-pvt-ip
    http_host_names    = ["*.enftbazudev.jaspercolin.com"]
    probepath          = "/api/assessment/v1/health"
    probedomain        = "api-client-dev.enftbazudev.jaspercolin.com"
    priority           = 1
    #cert_data          = filebase64("../certs/STAR-enftbazudev-jaspercolin-com-jul2025.pfx")
    cert_data          = module.enftbazudev_cert.secret_id
    cert_password      = module.cert_password.value
    zones              = [1, 2, 3]
    waf-policy-id      = module.waf.waf-policy-id

      # NEW: WebSocket configuration
    enable_websocket        = true
    nginx_dev_ingress_ip    = "10.56.16.34"
    websocket_host_name     = "api-client-dev.enftbazudev.jaspercolin.com"
    nginx_dev_probe_host    = "api-client-dev.enftbazudev.jaspercolin.com"
    nginx_dev_probe_path    = "/api/assessment/v1/health"

      # UAT WebSocket configuration
    nginx_uat_ingress_ip     = "10.57.16.34"
    websocket_uat_host_name  = "api-client-uat.enftbazudev.jaspercolin.com"
    nginx_uat_probe_host     = "api-client-uat.enftbazudev.jaspercolin.com"
    nginx_uat_probe_path     = "/api/assessment/v1/health"

}

# create local network gateway for site-to-site vpn
module "local_network_gwy" {
   source              = "../module-az-local-network-gwy"
   name                = "jc-${local.env}-localnetgwy"
   location            = var.location
   resourcegroup       = module.hub_rg.name
   onprem-pip          = "203.115.106.82"
   onprem-cidr         = ["192.168.40.0/24", "192.168.43.0/24", "192.168.30.0/24"]
}


# create vpn gateway for site-to-site vpn
module "vpn_gwy_pip" {
    source             = "../module-az-public-ip"
    name               = "jc-${local.env}-vpn-gwy-pip"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    zone               = []
    tags               = local.common_tags
}

# create virtual network gateway for site-to-site vpn
module virtual_network_gwy {
    source             = "../module-az-virtual-network-gwy"
    name               = "jc-${local.env}-vnetgwy"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    gwysubnet          = module.hub_subnet.subnet_out["GatewaySubnet"].id
    vpn_gwy_pip        = module.vpn_gwy_pip.id
}

# Get shared key from the azure Vault
module "shared-key" {
    source             = "../module-keyvault-data"
    secret_name        = "jc-s2s-vpn-psk"
    keyvault_id        = "/subscriptions/fadc0c41-ad76-4df0-8560-a4e844567514/resourceGroups/jc-infra-common-rg/providers/Microsoft.KeyVault/vaults/jc-infra-secrets-kv"
}

# create Site to site VPN
module "s2s" {
source                 = "../module-az-s2s"
name                   = "jc-${local.env}-s2s"
location               = var.location
resourcegroup          = module.hub_rg.name
vpn-gwy                = module.virtual_network_gwy.id
local-gwy              = module.local_network_gwy.id
shared-key             = module.shared-key.value
}

# public IP for firewall (UDR)
module "hub_fw_public_ip" {
    source             = "../module-az-public-ip"
    name               = "jc-${local.env}-hub-fw-public-ip"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    tags               = local.common_tags
    zone               = [1, 2, 3]
}

# Public IP for firewall management
module "hub_fw_mngmnt_public_ip" {
    source             = "../module-az-public-ip"
    name               = "jc-${local.env}-hub_fw_mngmnt_public_ip"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "Standard"
    sku_tier           = "Regional"
    tags               = local.common_tags
    zone               = [1, 2, 3]
}

# Create firewall in HUB for AKS outbound
module "hub_firewall" {
    source             = "../module-az-network-firewall"
    name               = "jc-${local.env}-hub-firewall"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    sku                = "AZFW_VNet"
    #sku_tier           = "Standard"
    sku_tier           = "Basic"
    mngmnt_subnet      = module.hub_subnet.subnet_out["AzureFirewallManagementSubnet"].id
    mngmnt_pip         = module.hub_fw_mngmnt_public_ip.id
    subnet             = module.hub_subnet.subnet_out["AzureFirewallSubnet"].id
    publicip           = module.hub_fw_public_ip.id
    tags               = local.common_tags
}

# Create WAF in hub to filter application inbound traffic
module "waf" {
    source = "../module-az-waf"
    name = "jc-waf"
    resourcegroup           = module.hub_rg.name
    location                = var.location
    blocked_countries       = ["CN", "RU", "KP", "IR"]
    #corporate_ip_ranges     = []
    rate_limit_threshold    = 100
    #admin_allowed_ips       = []
    tags                    = local.common_tags

}


#private DNS zone for grafana

module "grafana_pvt_dns" {
    source        = "../module-az-dns-zone"
    name          = "privatelink.grafana.azure.com"
    resourcegroup = module.hub_rg.name
    tags          = local.common_tags
}

# create prometheus log analytics and grafana
module "monitoring" {
  source            = "../module-az-monitoring"
  name              = "jc-${local.env}"
  resourcegroup     = module.hub_rg.name
  location          = var.location
  pvtdnszoneid      = module.grafana_pvt_dns.id
  subnet            = module.hub_subnet.subnet_out["vm-subnet"].id
  tags              = local.common_tags
}

# Role assignment for grafana to read from Prometheus
module "grafana_monitoring_reader" {
    source             = "../module-az-role-assignment"
    scope_id           = module.monitoring.prometheus_workspace_id
    object_id          = module.monitoring.grafana_monitoring_principle_id
    role               = "Monitoring Reader"
}

#################

#private DNS zone for storage accounts in spoke.
#zone created in hub for centralized management
module "blob_pvt_dns" {
    source        = "../module-az-dns-zone"
    name          = "privatelink.blob.core.windows.net"
    resourcegroup = module.hub_rg.name
    tags          = local.common_tags
}

# Link the DNS zone to hub VNet (REQUIRED)
module "blob_hub_dns_link" {
    source             = "../module-az-dns-zone-link"
    name               = "jc-hub-blob-dns-link"
    location           = var.location
    resourcegroup      = module.hub_rg.name
    dnszonename        = module.blob_pvt_dns.name
    vnetid             = module.hub_vnet.id
    tags               = local.common_tags
}

# create frontdoor profile in Hub. Origin group and origin are created in spoke
module "azure_hub_frontdoor" {
  source                        = "../module-az-hub-frontdoor"
  frontdoor_profile_name        = "jc-frontdoor-profile"
  frontdoor_endpoint_name       = "jc-frontdoor-endpoint"
  resource_group_name           = module.hub_rg.name
  location                      = var.location
  frontdoor_sku_name            = "Premium_AzureFrontDoor"
  tags                          = local.common_tags
}