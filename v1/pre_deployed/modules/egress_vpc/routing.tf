# Transit Gateway 유입 트래픽용 라우팅 테이블
resource "aws_route_table" "tgw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "egress-tgw-attachment-rt-${var.project_name}"
  }
}

# Transit Gateway 서브넷과 송신 경로 테이블 연결
resource "aws_route_table_association" "tgw" {
  subnet_id      = aws_subnet.tgw.id
  route_table_id = aws_route_table.tgw.id
}

# Transit Gateway 서브넷에서 NAT로 향하는 기본 경로
resource "aws_route" "tgw_default" {
  route_table_id         = aws_route_table.tgw.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main.id
}

# 송신 및 Spoke 반환 경로용 퍼블릭 라우팅 테이블
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "egress-public-rt-${var.project_name}"
  }
}

# 퍼블릭 서브넷과 NAT 라우팅 테이블 연결
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# 퍼블릭 서브넷에서 인터넷 게이트웨이로 향하는 기본 경로
resource "aws_route" "public_default" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}
