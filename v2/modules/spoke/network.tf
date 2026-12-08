# -----------------------------------------------------------------------------
# Spoke VPC 및 서브넷
# -----------------------------------------------------------------------------

# 워크로드와 Transit Gateway 연결용 Spoke VPC
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.spoke_name}-${var.project_name}"
  }
}

# Spoke EC2 인스턴스용 서브넷
resource "aws_subnet" "workload" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, 1)
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.spoke_name}-workload-${var.project_name}"
  }
}

# Spoke의 Transit Gateway 연결용 서브넷
resource "aws_subnet" "tgw" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 12, 0)
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.spoke_name}-tgw-${var.project_name}"
  }
}
