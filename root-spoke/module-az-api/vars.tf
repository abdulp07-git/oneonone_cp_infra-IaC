variable "name" {
  type = string
  default = ""
}

variable "location" {
  type = string
  default = ""
}

variable "resourcegroup" {
  type = string
  default = ""
}

variable "apim-name" {
  type = string
  default = ""
}

variable "display-name" {
  type = string
  default = ""
}

variable "path" {
  type = string
  default = ""
}

variable "protocols" {
  type = list(string)
}

variable "revision" {
  type = string
}