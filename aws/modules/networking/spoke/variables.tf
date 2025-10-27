variable "region" {
  description = "AWS region."
  type        = string
}

variable "name" {
  description = "Name for the spoke VPC."
  type        = string
}

variable "cidr" {
  description = "CIDR for the spoke VPC."
  type        = string
}

variable "hub_vpc_id" {
  description = "Hub VPC ID to peer with."
  type        = string
}

variable "hub_cidr" {
  description = "Hub VPC CIDR for routing."
  type        = string
}

variable "hub_rt_ids" {
  description = "Hub PRIVATE route table IDs to add routes into."
  type        = list(string)
}

variable "tags" {
  description = "Common tags."
  type        = map(string)
  default     = {}
}
