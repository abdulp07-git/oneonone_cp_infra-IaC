variable "location" {
  type    = string
  default = "centralindia"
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
      vnetcidr        = ["10.20.0.0/16"],
      subnet = {
        vmss-subnet = {
          cidr_block        = "10.20.0.0/20"
          is_nsg            = true
          delegation        = {}
          service_endpoints = []
        },
      },
    }
}
