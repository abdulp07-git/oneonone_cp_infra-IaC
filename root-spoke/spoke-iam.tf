
module "spoke_aks_acr_pull_role" {
    source             = "../module-az-role-assignment"
    scope_id           = local.hub_config.acr["${local.env}"]
    object_id          = module.spoke_aks.kubelet-identity
    role               = "AcrPull"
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

module "vmss_aks_admin_role" {
    source             = "../module-az-role-assignment"
    scope_id           = module.spoke_aks.aks_id
    object_id          = "d646c287-cd55-4459-9584-5e8cfe833c77" //VMSS identity ID
    role               = "Azure Kubernetes Service Cluster Admin Role"
}