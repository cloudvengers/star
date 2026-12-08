# 송신 VPC와 인터넷 간 연결
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "egress-igw-${var.project_name}"
  }
}

# NAT 게이트웨이의 고정 공인 IPv4 주소
resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "egress-nat-eip-${var.project_name}"
  }
}

# 퍼블릭 서브넷의 가용 영역 단위 NAT 게이트웨이
resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public.id

  tags = {
    Name = "egress-natgw-${var.project_name}"
  }

  depends_on = [aws_internet_gateway.main]
}
