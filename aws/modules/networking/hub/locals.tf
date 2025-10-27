data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  # fixed to 3 AZs
  azs = slice(data.aws_availability_zones.available.names, 0, 3)

  # equally split the hub cidr into 6 equal blocks
  # first 3 for PRIVATE, next 3 for PUBLIC
  _equal_blocks   = [for i in range(6) : cidrsubnet(var.cidr, 3, i)]
  private_subnets = slice(local._equal_blocks, 0, 3)
  public_subnets  = slice(local._equal_blocks, 3, 6)

  # Subnet names
  private_subnet_names = [for az in local.azs : "hub-private-${az}"]
  public_subnet_names  = [for az in local.azs : "hub-public-${az}"]
}
