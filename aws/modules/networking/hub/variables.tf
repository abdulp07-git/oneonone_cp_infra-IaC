variable "cidr" {
  description = "CIDR block for the Hub VPC."
  type        = string
}

variable "tags" {
  description = "Common tags applied to all Hub resources."
  type        = map(string)
  default     = {}
}