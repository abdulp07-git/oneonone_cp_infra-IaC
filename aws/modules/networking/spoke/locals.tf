# inherit provider from root

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  # fixed to 3 AZs
  azs = slice(data.aws_availability_zones.available.names, 0, 3)

  # equally split the spoke cidr into 3 equal blocks
  _equal_blocks   = [for i in range(3) : cidrsubnet(var.cidr, 3, i)]
  private_subnets = local._equal_blocks

  # mapping for route table associations
  spoke_rt_index_map = { for idx in range(3) : tostring(idx) => idx }
  hub_rt_index_map   = { for idx in range(length(var.hub_rt_ids)) : tostring(idx) => idx }

  # Subnet names
  private_subnet_names = [for az in local.azs : "${var.name}-private-${az}"]
}