# -----------------------------------------------------------------------------
# 공유 엔드포인트 서브넷 라우팅
# -----------------------------------------------------------------------------

# 공유 엔드포인트 서브넷의 반환 트래픽용 라우팅 테이블
resource "aws_route_table" "endpoint" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "shared-services-endpoints-rt-${var.project_name}"
  }
}

# 엔드포인트 서브넷과 반환 라우팅 테이블 연결
resource "aws_route_table_association" "endpoint" {
  subnet_id      = aws_subnet.endpoint.id
  route_table_id = aws_route_table.endpoint.id
}
