variable "name" {
  type    = string
  default = ""
}

variable "location" {
  type    = string
  default = ""
}

variable "resourcegroup" {
  type    = string
  default = ""
}

variable "vm_subnetid" {
  type    = string
  default = ""
}

variable "disk_type" {
  type    = string
  default = ""
}

variable "vm_size" {
  type    = string
  default = ""
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}

variable "vm-username" {
  type = string
  default = ""
}

variable "vm-password" {
  type = string
  default = ""
}