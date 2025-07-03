variable "name" {
  type    = string
  default = ""
}

variable "location" {
  type    = string
  default = ""
}

variable "tags" {
  description = ""
  type        = map(string)
  default     = {}
}