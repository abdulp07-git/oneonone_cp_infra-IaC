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

variable "source_image_id" {
  type = string
  default = "/subscriptions/83261914-9b74-49e3-9d65-511255d53333/resourceGroups/jc-commonResources-tf/providers/Microsoft.Compute/images/jc-bastion-vm-template"
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}