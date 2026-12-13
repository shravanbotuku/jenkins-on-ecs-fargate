data "aws_region" "current" {}

data "aws_caller_identity" "current" {}

# Zones in the region, skipping Local Zones that need an opt-in.
data "aws_availability_zones" "available" {
  #checkov:skip=CKV_AWS_394:Only the first two zones are used.
  state = "available"

  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

locals {
  # Two zones: the site keeps running if one zone fails.
  az_count = 2
  azs      = slice(data.aws_availability_zones.available.names, 0, local.az_count)

  # Subnets are cut from the VPC range. For 10.20.0.0/16:
  #   public  /24: 10.20.0.0/24,  10.20.1.0/24
  #   private /22: 10.20.16.0/22, 10.20.20.0/22 (bigger, because every Fargate task uses an IP)
  public_subnet_cidrs  = [for i in range(local.az_count) : cidrsubnet(var.vpc_cidr, 8, i)]
  private_subnet_cidrs = [for i in range(local.az_count) : cidrsubnet(var.vpc_cidr, 6, 4 + i)]

  nat_count = var.single_nat_gateway ? 1 : local.az_count
}

resource "aws_vpc" "vpc" {
  cidr_block = var.vpc_cidr

  # Needed for private DNS names (Cloud Map, EFS).
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.name}-vpc" }
}

# Removes all rules from the VPC's default security group, so nothing can use it by mistake.
resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.vpc.id

  tags = { Name = "${var.name}-default-do-not-use" }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.vpc.id

  tags = { Name = "${var.name}-igw" }
}
