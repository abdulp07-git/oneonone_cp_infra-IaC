variable "location" {
  type    = string
  default = "centralIndia"
}

locals {
  env = "${terraform.workspace}"
}

locals {
    common_tags = "${tomap({
        "Application" = "jcapp",
        "Owner"       = "enfin",
        "Stack"       = "data",
        "Environment" = "${terraform.workspace}"
    })}"
}

variable "spoke_cird_map" {
  default = {
    dev = {
      vnetcidr = ["10.0.0.0/16"],
      subnet = {
        AzureFirewallSubnet = {
          cidr_block = "10.0.0.0/20"
          is_nsg  = false
        },
        aks-subnet = {
          cidr_block = "10.0.16.0/20"
          is_nsg  = true
        },
        db-subnet = {
          cidr_block = "10.0.32.0/20"
          is_nsg  = true
        },
      },
      aks_svc_cidr =  ["10.0.48.0/20"],
      aks_svc_dns_ip =  "10.0.48.10",
    }
  }
}

variable "hub_cird_map" {
  default = {
    dev = {
      vnetcidr = ["10.1.0.0/16"],
      subnet = {
        AzureBastionSubnet = {
          cidr_block = "10.1.0.0/20"
          is_nsg  = true
        },
        vm-subnet = {
          cidr_block = "10.1.16.0/20"
          is_nsg  = true
        },
        apptier-subnet = {
          cidr_block = "10.1.32.0/20"
          is_nsg  = true
        },
        vpn-subnet = {
          cidr_block = "10.1.48.0/20"
          is_nsg  = true
        },
        apgw-subnet = {
          cidr_block = "10.1.64.0/20"
          is_nsg  = true
        },
        apim-subnet = {
          cidr_block = "10.1.80.0/20"
          is_nsg  = true
        },
      }
    }
  }
}