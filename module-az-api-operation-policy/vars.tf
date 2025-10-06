variable "apim-name" {
  description = "Name of APIM taken from APIM module"
  type = string
  default = ""
}

variable "api-name" {
  description = "Name of API taken from the hub vars.tf"
  type = string
  default = ""
}

variable "resourcegroup" {
  description = "Resource group for API policy"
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