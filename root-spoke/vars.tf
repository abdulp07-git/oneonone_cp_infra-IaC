variable "location" {
  type    = string
  default = "centralindia"
}

locals {
  env = "${terraform.workspace}"
}

locals {
    common_tags = "${tomap({
        "Application" = "jcapp",
        "Owner"       = "enfin",
        "Stack"       = "spoke",
        "Environment" = "${terraform.workspace}"
    })}"
}

variable "spoke_cird_map" {
  default = {
    dev = {
      vnetcidr        = ["10.56.0.0/16"],
      aks_svc_cidr    = ["172.16.0.0/20"],
      aks_svc_dns_ip  =  "172.16.0.10",
      subnet = {
        AzureFirewallSubnet = {
          cidr_block = "10.56.0.0/20"
          is_nsg  = false
          delegation = {}
          service_endpoints = []
        },
        aks-subnet = {
          cidr_block = "10.56.16.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        db-subnet = {
          cidr_block = "10.56.32.0/20"
          is_nsg  = true
          delegation = {
            name = "postgresdelegation"
            service = "Microsoft.DBforPostgreSQL/flexibleServers"
            actions = [
              "Microsoft.Network/virtualNetworks/subnets/join/action",
            ]
          }
          service_endpoints = ["Microsoft.Storage"]
        },
        shared-subnet = {
          cidr_block = "10.56.48.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
      },
    },

  qa = {
      vnetcidr        = ["10.57.0.0/16"],
      aks_svc_cidr    = ["172.16.16.0/20"],
      aks_svc_dns_ip  =  "172.16.16.10",
      subnet = {
        AzureFirewallSubnet = {
          cidr_block = "10.57.0.0/20"
          is_nsg  = false
          delegation = {}
          service_endpoints = []
        },
        aks-subnet = {
          cidr_block = "10.57.16.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        db-subnet = {
          cidr_block = "10.57.32.0/20"
          is_nsg  = true
          delegation = {
            name = "postgresdelegation"
            service = "Microsoft.DBforPostgreSQL/flexibleServers"
            actions = [
              "Microsoft.Network/virtualNetworks/subnets/join/action",
            ]
          }
          service_endpoints = ["Microsoft.Storage"]
        },
        shared-subnet = {
          cidr_block = "10.57.48.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
      },
    }

  }
}

locals {
  artifact = "${path.cwd}/default-hub-configs.json" 
  data = file(local.artifact)
  hub_config = jsondecode(local.data)
}