locals {
  hub_details = [
    {
      hubrgname       = "${module.hub_rg.name}"
      hubvnetname     = "${module.hub_vnet.name}"
      hubvnetid       = "${module.hub_vnet.id}"
      hubbastionvmid  = "${module.hub_bastion_vm.principal_id}"
      acr = {
              dev     = "${module.dev_acr.acr_id}"
              uat     = "${module.dev_acr.acr_id}"
      }
    }
  ]
}

resource "local_file" "hub_config_json" {
  content  = jsonencode(local.hub_details[0])
  filename = "${path.cwd}/${local.env}-configs.json"
  file_permission = "0644"
}