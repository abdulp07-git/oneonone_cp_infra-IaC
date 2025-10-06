variable "name" {
  description = "Name of the API for APIM"
  type = string
  default = ""
}

variable "location" {
  description = "Location of API"
  type = string
  default = ""
}

variable "resourcegroup" {
  description = "Resource group of API"
  type = string
  default = ""
}

variable "apim-name" {
  description = "Name of APIM"
  type = string
  default = ""
}

variable "display-name" {
  type = string
  default = ""
}

variable "path" {
  description = "API path"
  type = string
  default = ""
}

variable "protocols" {
  description = "Protocold used"
  type = list(string)
}

variable "revision" {
  type = string
}