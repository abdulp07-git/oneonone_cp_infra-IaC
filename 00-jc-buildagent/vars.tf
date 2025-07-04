variable "location" {
  type    = string
  default = "southindia"
}

variable "rg" {
  type    = string
  default = "jc-buildagent-rg"
}

variable "image" {
  type    = string
  default = ""
}

locals {
  env = "${terraform.workspace}"
}

locals {
    common_tags = "${tomap({
        "Application" = "jcapp",
        "Owner"       = "enfin",
        "Stack"       = "buildagent"
    })}"
}

variable "vmss_cird_map" {
  default = {
      vnetcidr        = ["192.168.1.0/24"],
      subnet = {
        vmss-subnet = {
          cidr_block        = "192.168.1.0/26"
          is_nsg            = true
          delegation        = {}
          service_endpoints = []
        },
      },
    }
}
