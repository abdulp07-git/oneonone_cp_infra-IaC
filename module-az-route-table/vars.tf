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

variable "fwprivateip" {
  description = "Private IP of the firewall to which UDR forward traffic"
  type    = string
  default = ""
}

variable "fwpublicip" {
  description = "firewall public IP"
  type    = string
  default = ""
}

variable "subnetid" {
  description = "The subnet in which the firewall is created."
  type    = string
  default = ""
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}