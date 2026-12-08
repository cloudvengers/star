# 인터넷 송신 전용 VPC
resource "aws_vpc" "main" {
  cidr_block           = var.egress_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "egress-${var.project_name}"
  }
}

# 송신 VPC의 Transit Gateway 연결용 서브넷
resource "aws_subnet" "tgw" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.egress_vpc_cidr, 12, 0)
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = false

  tags = {
    Name = "egress-tgw-attachment-${var.project_name}"
  }
}

# NAT 게이트웨이용 퍼블릭 서브넷
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.egress_vpc_cidr, 8, 1)
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = true

  tags = {
    Name = "egress-public-${var.project_name}"
  }
}
