# Spoke 연결의 방화벽 전달용 라우팅 테이블
resource "aws_ec2_transit_gateway_route_table" "spoke" {
  transit_gateway_id = aws_ec2_transit_gateway.main.id

  tags = {
    Name = "spoke-route-table-${var.project_name}"
  }
}

# 송신 VPC 반환 트래픽의 방화벽 전달용 라우팅 테이블
resource "aws_ec2_transit_gateway_route_table" "egress" {
  transit_gateway_id = aws_ec2_transit_gateway.main.id

  tags = {
    Name = "egress-route-table-${var.project_name}"
  }
}

# 검사 후 송신 VPC 또는 Spoke로 전달하는 라우팅 테이블
resource "aws_ec2_transit_gateway_route_table" "inspection" {
  transit_gateway_id = aws_ec2_transit_gateway.main.id

  tags = {
    Name = "inspection-route-table-${var.project_name}"
  }
}
