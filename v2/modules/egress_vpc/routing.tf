# -----------------------------------------------------------------------------
# Transit Gateway 서브넷 라우팅
# -----------------------------------------------------------------------------

# Transit Gateway에서 유입된 트래픽용 라우팅 테이블
resource "aws_route_table" "tgw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "egress-tgw-attachment-rt-${var.project_name}"
  }
}

# Transit Gateway 서브넷과 송신 라우팅 테이블 연결
resource "aws_route_table_association" "tgw" {
  subnet_id      = aws_subnet.tgw.id
  route_table_id = aws_route_table.tgw.id
}

# Transit Gateway 서브넷에서 NAT 게이트웨이로 향하는 기본 경로
resource "aws_route" "tgw_default" {
  route_table_id         = aws_route_table.tgw.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main.id
}
