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
  {
    name   = "trial-and-demo-get"
    method = "GET"
    url    = "/trial-and-demo/api/*"
    policy = "backend.xml"
  },
  {
    name   = "trial-and-demo-post"
    method = "POST"
    url    = "/trial-and-demo/api/*"
    policy = "backend.xml"
  },
  {
    name   = "cms-get"
    method = "GET"
    url    = "/cms/api/*"
    policy = "backend.xml"
  },
  {
    name   = "cms"
    method = "POST"
    url    = "/cms/api/*"
    policy = "backend.xml"
  },
  {
    name   = "task-manager-get"
    method = "GET"
    url    = "/task-manager/api/*"
    policy = "backend.xml"
  },
  {
    name   = "task-manager"
    method = "POST"
    url    = "/task-manager/api/*"
    policy = "backend.xml"
  },
  {
    name   = "tenant-manager-get"
    method = "GET"
    url    = "/tenant-manager/api/*"
    policy = "backend.xml"
  },
  {
    name   = "tenant-manager"
    method = "POST"
    url    = "/tenant-manager/api/*"
    policy = "backend.xml"
  },
  {
    name   = "client-service-get"
    method = "GET"
    url    = "/client-service/api/*"
    policy = "backend.xml"
  },
  {
    name   = "client-service"
    method = "POST"
    url    = "/client-service/api/*"
    policy = "backend.xml"
  },
  {
    name   = "audit-logs-get"
    method = "GET"
    url    = "/audit-logs/api/*"
    policy = "backend.xml"
  },
  {
    name   = "audit-logs"
    method = "POST"
    url    = "/audit-logs/api/*"
    policy = "backend.xml"
  },
  {
    name   = "admin-tenant-get"
    method = "GET"
    url    = "/admin-tenant/api/*"
    policy = "backend.xml"
  },
  {
    name   = "admin-tenant"
    method = "POST"
    url    = "/admin-tenant/api/*"
    policy = "backend.xml"
  },
  {
    name   = "admin-logs-get"
    method = "GET"
    url    = "/admin-logs/api/*"
    policy = "backend.xml"
  },
  {
    name   = "admin-logs"
    method = "POST"
    url    = "/admin-logs/api/*"
    policy = "backend.xml"
  },
  {
    name   = "reels-service-get"
    method = "GET"
    url    = "/reels-service/api/*"
    policy = "backend.xml"
  },
  {
    name   = "reels-service"
    method = "POST"
    url    = "/reels-service/api/*"
    policy = "backend.xml"
  },
  {
    name   = "clips-service-get"
    method = "GET"
    url    = "/clips-service/api/*"
    policy = "backend.xml"
  },
  {
    name   = "clips-service"
    method = "POST"
    url    = "/clips-service/api/*"
    policy = "backend.xml"
  },
  {
    name   = "video-transcoding-get"
    method = "GET"
    url    = "/video-transcoding/api/*"
    policy = "backend.xml"
  },
  {
    name   = "video-transcoding"
    method = "POST"
    url    = "/video-transcoding/api/*"
    policy = "backend.xml"
  },
  {
    name   = "file-upload-get"
    method = "GET"
    url    = "/file-upload/api/*"
    policy = "backend.xml"
  },
  {
    name   = "file-upload"
    method = "POST"
    url    = "/file-upload/api/*"
    policy = "backend.xml"
  },
  {
    name   = "projects-get"
    method = "GET"
    url    = "/projects/api/*"
    policy = "backend.xml"
  },
  {
    name   = "projects"
    method = "POST"
    url    = "/projects/api/*"
    policy = "backend.xml"
  },
  {
    name   = "participants-get"
    method = "GET"
    url    = "/participants/api/*"
    policy = "backend.xml"
  },
  {
    name   = "participants"
    method = "POST"
    url    = "/participants/api/*"
    policy = "backend.xml"
  },
  {
    name   = "client-frontend-get"
    method = "GET"
    url    = "/client-frontend/*"
    policy = "backend.xml"
  },
  {
    name   = "client-frontend"
    method = "POST"
    url    = "/client-frontend/*"
    policy = "backend.xml"
  },
  {
    name   = "admin-frontend-get"
    method = "GET"
    url    = "/admin-frontend/*"
    policy = "backend.xml"
  },
  {
    name   = "admin-frontend"
    method = "POST"
    url    = "/admin-frontend/*"
    policy = "backend.xml"
  },
  {
    name   = "admin-service-get"
    method = "GET"
    url    = "/admin-service/api/*"
    policy = "backend.xml"
  },
  {
    name   = "admin-service"
    method = "POST"
    url    = "/admin-service/api/*"
    policy = "backend.xml"
  },
  {
    name   = "subscription-get"
    method = "GET"
    url    = "/subscription/api/*"
    policy = "backend.xml"
  },
  {
    name   = "subscription"
    method = "POST"
    url    = "/subscription/api/*"
    policy = "backend.xml"
  },
  {
    name   = "healthCheck-get"
    method = "GET"
    url    = "/trial-and-demo/api/v1/health"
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