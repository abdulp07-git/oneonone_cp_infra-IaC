output "hub" {
  description = "Hub VPC info."
  value = {
    vpc_id                  = module.hub.vpc_id
    vpc_cidr                = module.hub.vpc_cidr
    public_subnet_ids       = module.hub.public_subnet_ids
    private_subnet_ids      = module.hub.private_subnet_ids
    private_route_table_ids = module.hub.private_route_table_ids
  }
}

output "spokes" {
  description = "All spoke VPC info keyed by name."
  value = {
    for k, m in module.spoke :
    k => {
      vpc_id                  = m.vpc_id
      vpc_cidr                = m.vpc_cidr
      private_subnet_ids      = m.private_subnet_ids
      private_route_table_ids = m.private_route_table_ids
    }
  }
}