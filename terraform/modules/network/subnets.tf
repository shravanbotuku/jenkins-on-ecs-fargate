# Public subnets: only the load balancer and the NAT gateway live here.
resource "aws_subnet" "public" {
  count = local.az_count

  vpc_id            = aws_vpc.vpc.id
  cidr_block        = local.public_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  # Nothing here gets a public IP automatically.
  map_public_ip_on_launch = false

  tags = { Name = "${var.name}-public-${local.azs[count.index]}" }
}

# Private subnets: Jenkins, the build agents and EFS. They reach the internet only through NAT.
resource "aws_subnet" "private" {
  count = local.az_count

  vpc_id            = aws_vpc.vpc.id
  cidr_block        = local.private_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = { Name = "${var.name}-private-${local.azs[count.index]}" }
}
