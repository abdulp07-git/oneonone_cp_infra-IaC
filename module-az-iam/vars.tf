variable "name" {
  type    = string
  default = ""
}

variable "acr_id" {
  type    = string
  default = ""
}

variable "acr_readers" {
  type    = list(string)
  default = []
}

variable "aks_id" {
  type    = string
  default = ""
}

variable "aks_admins" {
  type    = list(string)
  default = []
}