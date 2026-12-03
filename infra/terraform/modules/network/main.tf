variable "cluster_name" {
  type = string
}

data "aws_availability_zones" "available" {
  state = "available"

  # EKS disallows these physical zones (zone names vary by account).
  exclude_zone_ids = ["use1-az3", "usw1-az2", "cac1-az3"]

  filter {
    name   = "zone-type"
    values = ["availability-zone"]
  }
}

locals {
  vpc_cidr = "10.40.0.0/16"
  public_subnets = {
    for i, az in slice(sort(data.aws_availability_zones.available.names), 0, 2) :
    az => cidrsubnet(local.vpc_cidr, 8, i)
  }
}

resource "aws_vpc" "lab" {
  cidr_block           = local.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = var.cluster_name }
}

resource "aws_internet_gateway" "lab" {
  vpc_id = aws_vpc.lab.id
}

# Public worker subnets keep the lab free of NAT gateways.
resource "aws_subnet" "public" {
  for_each = local.public_subnets

  vpc_id                  = aws_vpc.lab.id
  availability_zone       = each.key
  cidr_block              = each.value
  map_public_ip_on_launch = true
  tags                    = { Name = "${var.cluster_name}-${each.key}" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.lab.id
}

resource "aws_route" "internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.lab.id
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

output "subnet_ids" {
  value = [for subnet in aws_subnet.public : subnet.id]

  # Workers need internet egress to bootstrap and pull images.
  depends_on = [aws_route.internet, aws_route_table_association.public]
}
