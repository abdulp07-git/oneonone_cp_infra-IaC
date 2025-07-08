data "azuread_client_config" "current" {}
module "spoke_aks_acr_pull_role" {
    source             = "../module-az-role-assignment"
    scope_id           = local.hub_config.acr["${local.env}"]
    object_id          = module.spoke_aks.kubelet-identity
    role               = "AcrPull"
}

module "vmss_push_role" {
    source             = "../module-az-role-assignment"
    scope_id           = local.hub_config.acr["${local.env}"]
    object_id          = "23db16da-5215-4a93-9efb-63d681c72520" //VMSS identity ID
    role               = "AcrPush"
}

module "vm_aks_admin_role" {
    source             = "../module-az-role-assignment"
    scope_id           = module.spoke_aks.aks_id
    object_id          = local.hub_config.hubbastionvmid
    role               = "Azure Kubernetes Service Cluster Admin Role"
}

module "spoke_aks_network_contributor" {
    source             = "../module-az-role-assignment"
    scope_id           = module.spoke_subnet.subnet_out["aks-subnet"].id
    object_id          = module.spoke_aks.principal_id
    role               = "Network Contributor"
}

module "serviceconnecton_aks_admin_role" {
    source             = "../module-az-role-assignment"
    scope_id           = module.spoke_aks.aks_id
    object_id          = data.azuread_client_config.current.object_id
    role               = "Azure Kubernetes Service Cluster Admin Role"
}