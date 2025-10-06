variable "name" {
  description = "Name of the DNS zone need to be created"
  type    = string
  default = ""
}

variable "resourcegroup" {
  type    = string
  default = ""
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}
