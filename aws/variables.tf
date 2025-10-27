variable "region" {
  description = "AWS region to deploy resources."
  type        = string
  default     = "us-east-2"
}

variable "hub_cidr" {
  description = "CIDR block for the Hub VPC."
  type        = string
}

variable "spokes_cidrs" {
  description = "Map of spoke names to their CIDRs."
  type        = map(string)
}

variable "tags" {
  description = "Common tags applied to all resources."
  type        = map(string)
  default     = {
    ManagedBy = "Terraform"
  }
}