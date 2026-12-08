# -----------------------------------------------------------------------------
# 워크로드 서브넷 및 연결 서브넷 라우팅
# -----------------------------------------------------------------------------

# Spoke 워크로드 서브넷용 라우팅 테이블
resource "aws_route_table" "workload" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.spoke_name}-workload-rt-${var.project_name}"
  }
}

# 워크로드 서브넷과 라우팅 테이블 연결
resource "aws_route_table_association" "workload" {
  subnet_id      = aws_subnet.workload.id
  route_table_id = aws_route_table.workload.id
}

# Spoke의 Transit Gateway 서브넷용 라우팅 테이블
resource "aws_route_table" "tgw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.spoke_name}-tgw-rt-${var.project_name}"
  }
}

# Transit Gateway 서브넷과 라우팅 테이블 연결
resource "aws_route_table_association" "tgw" {
  subnet_id      = aws_subnet.tgw.id
  route_table_id = aws_route_table.tgw.id
}
