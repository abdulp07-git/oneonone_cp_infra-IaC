variable "location" {}
variable "resource_group_name" {}
variable "virtual_network_name" {}
variable "subnet_name" {}
variable "vm_name" {}
variable "vm_size" {}
variable "admin_username" {}
variable "admin_password" {}
variable "image_publisher" {}
variable "image_offer" {}
variable "image_sku" {}
variable "image_version" {}
variable "client_vm_user" {
  description = "Client VM User"
  type = string
  
}
variable "client_vm_password" {
  description = "The admin password for the client VM"
  type        = string
  sensitive   = true
}


