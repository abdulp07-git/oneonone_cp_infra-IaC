module "vmss_push_role" {
    source             = "../module-az-role-assignment"
    scope_id           = module.app_acr.acr_id
    object_id          = "f2c4c718-b358-403a-ab18-937d91a6843f" //VMSS identity ID
    role               = "AcrPush"
}