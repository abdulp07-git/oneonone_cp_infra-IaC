variable "apim-name" {
  type = string
  default = ""
}

variable "api-name" {
  type = string
  default = ""
}

variable "resourcegroup" {
  type = string
  default = ""
}

variable "api_operations" {
  description = "List of Operations"
  type = list(object({
    name = string
    method = string
    url = string
    policy = string
  }))
}