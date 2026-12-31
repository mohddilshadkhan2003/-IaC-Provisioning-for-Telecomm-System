data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_vpc" "telecom_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name = "${local.project_name}-vpc"
  })
}

resource "aws_subnet" "telecom_subnet" {
  vpc_id                  = aws_vpc.telecom_vpc.id
  cidr_block              = var.subnet_cidr
  map_public_ip_on_launch = true
  availability_zone       = "${var.aws_region}a"

  tags = merge(local.common_tags, {
    Name = "${local.project_name}-subnet"
  })
}

resource "aws_internet_gateway" "telecom_igw" {
  vpc_id = aws_vpc.telecom_vpc.id

  tags = merge(local.common_tags, {
    Name = "${local.project_name}-igw"
  })
}

resource "aws_route_table" "telecom_rt" {
  vpc_id = aws_vpc.telecom_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.telecom_igw.id
  }

  tags = merge(local.common_tags, {
    Name = "${local.project_name}-route-table"
  })
}

resource "aws_route_table_association" "telecom_rta" {
  subnet_id      = aws_subnet.telecom_subnet.id
  route_table_id = aws_route_table.telecom_rt.id
}

resource "aws_security_group" "telecom_sg" {
  name        = "${local.project_name}-sg"
  description = "Security group for the telecom IaC demo instance"
  vpc_id      = aws_vpc.telecom_vpc.id

  ingress {
    description = "SSH restricted by allowed_ssh_cidr"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.allowed_http_cidr]
  }

  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.allowed_https_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${local.project_name}-sg"
  })
}
