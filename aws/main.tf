# -------- HUB VPC --------
module "hub" {
  source = "./modules/networking/hub"  
  cidr = var.hub_cidr
  tags = var.tags
}

# -------- SPOKES VPC (Each with automatic peering to Hub) --------
module "spoke" {
  source = "./modules/networking/spoke"

  for_each = var.spokes_cidrs

  region       = var.region
  name         = "spoke-${each.key}"
  cidr         = each.value
  hub_vpc_id   = module.hub.vpc_id
  hub_cidr     = module.hub.vpc_cidr
  hub_rt_ids   = module.hub.private_route_table_ids
  tags         = merge(var.tags, { Environment = each.key })
}