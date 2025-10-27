output "vpc_id" {
  description = "Hub VPC ID."
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "CIDR of the Hub VPC."
  value       = var.cidr
}

output "public_subnet_ids" {
  description = "Public subnet IDs of the Hub."
  value       = module.vpc.public_subnets
}

output "private_subnet_ids" {
  description = "Private subnet IDs of the Hub."
  value       = module.vpc.private_subnets
}

output "private_route_table_ids" {
  description = "Private route table IDs of the Hub."
  value       = module.vpc.private_route_table_ids
}

output "outputs" {
  description = "All primary hub outputs as a map."
  value = {
    vpc_id                  = module.vpc.vpc_id
    vpc_cidr                = var.cidr
    public_subnet_ids       = module.vpc.public_subnets
    private_subnet_ids      = module.vpc.private_subnets
    private_route_table_ids = module.vpc.private_route_table_ids
  }
}