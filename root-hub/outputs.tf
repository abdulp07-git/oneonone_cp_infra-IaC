
# Hub parameters needed in spoke network
# These parameters will be published in pipe line as Json then will be downloaded 
# when building spoke components
locals {
  hub_details = [
    {
      hubrgname                     = "${module.hub_rg.name}"
      hubvnetname                   = "${module.hub_vnet.name}"
      hubvnetid                     = "${module.hub_vnet.id}"
      hubbastionvmid                = "${module.hub_bastion_vm.principal_id}"
      firewallpubip                 = "${module.hub_fw_public_ip.ip}"
      firewallpvtip                 = "${module.hub_firewall.privateip}"
      blob_pvt_dnszone_id           = "${module.blob_pvt_dns.id}"
      frontdoor_profile_id          = "${module.azure_hub_frontdoor.frontdoor_profile_id}"
      frontdoor_endpoint_id         = "${module.azure_hub_frontdoor.frontdoor_endpoint_id}"
      grafana_monitoring_principle_id = "${module.monitoring.grafana_monitoring_principle_id}"
      data_collection_rule_id         = "${module.monitoring.data_collection_rule_id}"
      log_analytics_workspace_id      = "${module.monitoring.log_analytics_workspace_id}"
      prometheus_workspace_id         = "${module.monitoring.prometheus_workspace_id}"
      #insights_id                     = "${module.monitoring.insights_id}"
      acr = {
              dev     = "${module.app_acr.acr_id}"
              uat     = "${module.app_acr.acr_id}"
      }
    }
  ]
}

resource "local_file" "hub_config_json" {
  content  = jsonencode(local.hub_details[0])
  filename = "${var.temp_dir}/${local.env}-configs.json"
  file_permission = "0644"
}