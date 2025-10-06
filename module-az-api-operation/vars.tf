variable "apim-name" {
  description = "APIM name from apim module"
  type = string
  default = ""
}

variable "api-name" {
  description = "API name from API module"
  type = string
  default = ""
}

variable "resourcegroup" {
  description = "APIM resource group"
  type = string
  default = ""
}

variable "api_operations" {
  description = "List of Operations"
  type = list(object({
    name = string
    method = string
    url = string
    policy = string
  }))
}