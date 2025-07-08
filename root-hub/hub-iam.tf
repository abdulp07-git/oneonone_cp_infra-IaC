module "vmss_push_role" {
    source             = "../module-az-role-assignment"
    scope_id           = module.app_acr.acr_id
    object_id          = "23db16da-5215-4a93-9efb-63d681c72520" //VMSS identity ID
    role               = "AcrPush"
}