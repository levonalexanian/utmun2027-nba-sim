resource "aws_vpc" "app" {
  cidr_block                       = "10.64.0.0/24"
  assign_generated_ipv6_cidr_block = true
  enable_dns_support               = true
  enable_dns_hostnames             = true
}

data "aws_availability_zones" "available" {
  state = "available"
  filter {
    name   = "opt-in-status"
    values = ["opt-in-not-required"]
  }
}

resource "aws_subnet" "app" {
  vpc_id                          = aws_vpc.app.id
  cidr_block                      = aws_vpc.app.cidr_block
  ipv6_cidr_block                 = cidrsubnet(aws_vpc.app.ipv6_cidr_block, 8, 0)
  availability_zone               = coalesce(var.availability_zone, data.aws_availability_zones.available.names[0])
  assign_ipv6_address_on_creation = true
}

resource "aws_egress_only_internet_gateway" "app" {
  vpc_id = aws_vpc.app.id
}

resource "aws_route_table" "app" {
  vpc_id = aws_vpc.app.id
}

resource "aws_route" "ipv6" {
  route_table_id              = aws_route_table.app.id
  destination_ipv6_cidr_block = "::/0"
  egress_only_gateway_id      = aws_egress_only_internet_gateway.app.id
}

resource "aws_route_table_association" "app" {
  subnet_id      = aws_subnet.app.id
  route_table_id = aws_route_table.app.id
}

resource "aws_security_group" "origin" {
  name        = "${var.project_name}-origin"
  description = "Outbound-only origin for Cloudflare Tunnel and Systems Manager"
  vpc_id      = aws_vpc.app.id
}

resource "aws_vpc_security_group_egress_rule" "https" {
  security_group_id = aws_security_group.origin.id
  cidr_ipv6         = "::/0"
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

resource "aws_vpc_security_group_egress_rule" "tunnel" {
  for_each = {
    for pair in setproduct(["tcp", "udp"], ["a0", "a8"], range(1, 11)) :
    join("-", pair) => pair
  }
  security_group_id = aws_security_group.origin.id
  cidr_ipv6         = "2606:4700:${each.value[1]}::${each.value[2]}/128"
  ip_protocol       = each.value[0]
  from_port         = 7844
  to_port           = 7844
}

resource "aws_vpc_security_group_egress_rule" "icmpv6" {
  security_group_id = aws_security_group.origin.id
  cidr_ipv6         = "::/0"
  ip_protocol       = "icmpv6"
  from_port         = -1
  to_port           = -1
}
