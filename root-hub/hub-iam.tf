# Role assignment for VMSS to push images to ACR
module "vmss_push_role" {
    source             = "../module-az-role-assignment"
    scope_id           = module.app_acr.acr_id
    object_id          = "d646c287-cd55-4459-9584-5e8cfe833c77" //VMSS identity ID
    role               = "AcrPush"
}