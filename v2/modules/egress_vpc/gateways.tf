# -----------------------------------------------------------------------------
# 인터넷 게이트웨이 및 NAT 게이트웨이
# -----------------------------------------------------------------------------

# 송신 VPC의 인터넷 게이트웨이
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "egress-igw-${var.project_name}"
  }
}

# Spoke의 인터넷 송신 주소 변환용 리전 NAT 게이트웨이
resource "aws_nat_gateway" "main" {
  depends_on = [aws_internet_gateway.main]

  availability_mode = "regional"
  vpc_id            = aws_vpc.main.id

  tags = {
    Name = "egress-natgw-${var.project_name}"
  }
}
