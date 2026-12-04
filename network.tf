resource "aws_vpc" "aguafix" {
  cidr_block           = "10.45.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.aguafix.id
  cidr_block              = "10.45.1.0/24"
  map_public_ip_on_launch = true
}

resource "aws_internet_gateway" "aguafix" {
  vpc_id = aws_vpc.aguafix.id
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.aguafix.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.aguafix.id
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "api" {
  name   = "aguafix-api"
  vpc_id = aws_vpc.aguafix.id
}

resource "aws_security_group" "ssh_tunnel" {
  name   = "aguafix-ssh-tunnel"
  vpc_id = aws_vpc.aguafix.id
}

resource "aws_vpc_security_group_ingress_rule" "web" {
  for_each          = toset(["80", "443"])
  security_group_id = aws_security_group.api.id
  ip_protocol       = "tcp"
  from_port         = tonumber(each.value)
  to_port           = tonumber(each.value)
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id            = aws_security_group.api.id
  referenced_security_group_id = aws_security_group.ssh_tunnel.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
}

resource "aws_vpc_security_group_egress_rule" "ssh_tunnel" {
  security_group_id            = aws_security_group.ssh_tunnel.id
  referenced_security_group_id = aws_security_group.api.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
}

resource "aws_vpc_security_group_egress_rule" "api" {
  security_group_id = aws_security_group.api.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_ec2_instance_connect_endpoint" "aguafix" {
  subnet_id          = aws_subnet.public.id
  security_group_ids = [aws_security_group.ssh_tunnel.id]
  preserve_client_ip = false
}
