# -----------------------------------------------------------------------------
# 공유 서비스 VPC 및 서브넷
# -----------------------------------------------------------------------------

# Systems Manager 엔드포인트 공유용 VPC
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "shared-services-${var.project_name}"
  }
}

# 공유 서비스 VPC의 Transit Gateway 연결용 서브넷
resource "aws_subnet" "tgw" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 12, 0)
  availability_zone = var.availability_zone

  tags = {
    Name = "shared-services-tgw-${var.project_name}"
  }
}

# 공유 엔드포인트의 네트워크 인터페이스용 서브넷
resource "aws_subnet" "endpoint" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 8, 1)
  availability_zone = var.availability_zone

  tags = {
    Name = "shared-services-endpoints-${var.project_name}"
  }
}
