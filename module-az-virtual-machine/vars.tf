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

variable "imageid" {
  type = string
}

variable "temp_dir" {
  description = "To publish pem file in the pipeline"
  type = string
  default = ""
}

variable "enable_public_ip" {
  description = "Enable public IP for the VM"
  type        = bool
  default     = false
}

variable "public_ip_allocation_method" {
  description = "Allocation method for public IP"
  type        = string
  default     = "Static"
}

variable "public_ip_sku" {
  description = "SKU for public IP"
  type        = string
  default     = "Standard"
}