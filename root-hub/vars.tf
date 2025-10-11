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
  description = "Vnet subnet details"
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
        },
        AzureFirewallSubnet = {
          cidr_block = "10.55.96.0/20"
          is_nsg  = false
          delegation = {}
          service_endpoints = []
        },
        AzureFirewallManagementSubnet = {
          cidr_block = "10.55.112.0/20"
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
  
  {
    name   = "api-get"
    method = "GET"
    url    = "/api/*"
    policy = "backend.xml"
  },
  {
    name   = "api-post"
    method = "POST"
    url    = "/api/*"
    policy = "backend.xml"
  },
  {
    name   = "api-option"
    method = "OPTIONS"
    url    = "/api/*"
    policy = "backend.xml"
  },
  {
    name   = "api-put"
    method = "PUT"
    url    = "/api/*"
    policy = "backend.xml"
  },
  {
    name   = "api-delete"
    method = "DELETE"
    url    = "/api/*"
    policy = "backend.xml"
  },
  {
    name   = "api-patch"
    method = "PATCH"
    url    = "/api/*"
    policy = "backend.xml"
  },

  {
    name   = "healthCheck-get"
    method = "GET"
    url    = "/api/trial-and-demo/v1/health"
    policy = "backend.xml"
  },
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

variable "temp_dir" {
  type = string
  default = ""
}


variable "common-network" {
  default = {
    common-vnet = {
      vnetcidr = ["10.75.0.0/16"],
      subnet = {
        vm-subnet = {
          cidr_block = "10.75.0.0/20"
          is_nsg  = true
          delegation = {}
          service_endpoints = []
        }
      }
    }
  }
}