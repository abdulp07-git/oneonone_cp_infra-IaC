module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.21.0"

  name = "hub"
  cidr = var.cidr

  azs                 = local.azs
  private_subnets     = local.private_subnets
  public_subnets      = local.public_subnets
  private_subnet_names = local.private_subnet_names
  public_subnet_names  = local.public_subnet_names

  enable_dns_support   = true
  enable_dns_hostnames = true

  create_igw             = true
  enable_nat_gateway     = true
  single_nat_gateway     = true
  one_nat_gateway_per_az = false

  enable_flow_log = false

  tags = var.tags
}