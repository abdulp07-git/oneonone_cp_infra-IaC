module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.21.0"

  name = var.name
  cidr = var.cidr

  azs                 = local.azs
  private_subnets     = local.private_subnets
  private_subnet_names = local.private_subnet_names

  enable_dns_support   = true
  enable_dns_hostnames = true

  create_igw         = false
  enable_nat_gateway = false
  enable_flow_log    = false

  tags = var.tags
}

# Peering to Hub
resource "aws_vpc_peering_connection" "peer" {
  vpc_id      = module.vpc.vpc_id
  peer_vpc_id = var.hub_vpc_id
  auto_accept = true
  tags        = merge(var.tags, { Name = "${var.name}-to-hub" })
}

# Spoke -> Hub routes
resource "aws_route" "spoke_to_hub" {
  for_each = local.spoke_rt_index_map

  route_table_id            = module.vpc.private_route_table_ids[each.value]
  destination_cidr_block    = var.hub_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.peer.id
}

# Hub -> Spoke routes
resource "aws_route" "hub_to_spoke" {
  for_each = local.hub_rt_index_map

  route_table_id            = var.hub_rt_ids[each.value]
  destination_cidr_block    = var.cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.peer.id
}