variable "location" {
  type    = string
  default = "southindia"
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
      vnetcidr        = ["10.0.0.0/16"],
      aks_svc_cidr    = ["10.0.48.0/20"],
      aks_svc_dns_ip  =  "10.0.48.10",
      subnet = {
        AzureFirewallSubnet = {
          cidr_block = "10.0.0.0/20"
          is_nsg  = false
          delegation = {}
          service_endpoints = []
        },
        aks-subnet = {
          cidr_block = "10.0.16.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        db-subnet = {
          cidr_block = "10.0.32.0/20"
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
      },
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
          delegation = {}
          service_endpoints = []
        },
        vm-subnet = {
          cidr_block = "10.1.16.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        vpn-subnet = {
          cidr_block = "10.1.32.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        apgw-subnet = {
          cidr_block = "10.1.48.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        apim-subnet = {
          cidr_block = "10.1.64.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        },
        GatewaySubnet = {
          cidr_block = "10.1.80.0/20"
          is_nsg  = false
          delegation = {}
          service_endpoints = []
        },
      }
    }
  }
}

variable "api_operations" {
  default = [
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
  {
    name   = "catch-all"
    method = "GET"
    url    = "/*"
    policy = "backend.xml"
  }
]
}