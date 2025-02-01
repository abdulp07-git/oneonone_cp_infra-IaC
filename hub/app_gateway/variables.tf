variable "gateway_name" {
  description = "The name of the Application Gateway"
  type        = string
}

variable "public_ip_name" {
  description = "The name of the public IP for the Application Gateway"
  type        = string
}

variable "waf_subnet_id" {
  description = "The ID of the WAF subnet"
  type        = string
}

variable "resource_group_name" {
  description = "The name of the resource group"
  type        = string
}

variable "location" {
  description = "The location for the resources"
  type        = string
}

variable "tags" {
  description = "Tags to assign to the resources"
  type        = map(string)
  default     = {}
}

variable "waf_policy_name" {
  description = "Name of the Web Application Firewall Policy"
  type        = string
  default     = "default-waf-policy" # You can replace this with your desired default name
}

