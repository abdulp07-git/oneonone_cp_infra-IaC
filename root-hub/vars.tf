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
        "Stack"       = "hub",
        "Environment" = "${terraform.workspace}"
    })}"
}

variable "hub_cird_map" {
  default = {
    default-hub = {
      vnetcidr = ["10.55.0.0/16"],
      subnet = {
        AzureBastionSubnet = {
          cidr_block = "10.55.0.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        vm-subnet = {
          cidr_block = "10.55.16.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        vpn-subnet = {
          cidr_block = "10.55.32.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        apgw-subnet = {
          cidr_block = "10.55.48.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        apim-subnet = {
          cidr_block = "10.55.64.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        GatewaySubnet = {
          cidr_block = "10.55.80.0/20"
          is_nsg  = false
          delegation = {}
          service_endpoints = []
        }
      }
    }
  }
}

variable "api_operations" {
  default = [
  /**
  {
    name   = "trial-and-demo"
    method = "GET"
    url    = "/api/trial-and-demo/*"
    policy = "backend.xml"
  },
  {
    name   = "trial-and-demo-post"
    method = "POST"
    url    = "/api/trial-and-demo/*"
    policy = "backend.xml"
  },
  {
    name   = "trial-and-demo-patch"
    method = "PATCH"
    url    = "/api/trial-and-demo/*"
    policy = "backend.xml"
  },
  {
    name   = "trial-and-demo-delete"
    method = "DELETE"
    url    = "/api/trial-and-demo/*"
    policy = "backend.xml"
  },
  {
    name   = "healthCheck"
    method = "GET"
    url    = "/api/trial-and-demo/v1/health"
    policy = "backend.xml"
  },
  **/
  {
    name   = "catch-all-get"
    method = "GET"
    url    = "/*"
    policy = "backend.xml"
  },
  {
    name   = "catch-all-post"
    method = "POST"
    url    = "/*"
    policy = "backend.xml"
  }
]
}