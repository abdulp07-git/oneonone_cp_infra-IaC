output "vpc_id" {
  value       = module.vpc.vpc_id
  description = "Spoke VPC ID."
}

# Use the input CIDR we provided to the module
output "vpc_cidr" {
  value       = var.cidr
  description = "Spoke VPC CIDR."
}

output "private_subnet_ids" {
  value       = module.vpc.private_subnets
  description = "Private subnet IDs in the spoke."
}

output "private_route_table_ids" {
  value       = module.vpc.private_route_table_ids
  description = "Private route table IDs in the spoke."
}

output "outputs" {
  value = {
    vpc_id                  = module.vpc.vpc_id
    vpc_cidr                = var.cidr
    private_subnet_ids      = module.vpc.private_subnets
    private_route_table_ids = module.vpc.private_route_table_ids
  }
  description = "All primary outputs for the spoke."
}