variable "location" {
  type = string
  default = ""
}

variable "resourcegroup" {
  type = string
  default = ""
}

variable "name" {
  type = string
  default = ""
}

variable "domain-name" {
  type = string
  default = ""
}

variable "cert_data" {
  type = string
  default = "value"
}

variable "cert_password" {
  type = string
  default = ""
}

variable "apim-subnet" {
  type = string
  default = ""
}

variable "publisher-name" {
  type = string
  default = ""
}

variable "publisher-email" {
  type = string
  default = ""
}

variable "apim-sku" {
  type = string
  default = ""
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}
