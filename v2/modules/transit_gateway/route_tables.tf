# -----------------------------------------------------------------------------
# Transit Gateway 라우팅 테이블
# -----------------------------------------------------------------------------

# Spoke·송신·검사 트래픽별 Transit Gateway 라우팅 테이블
resource "aws_ec2_transit_gateway_route_table" "main" {
  for_each = toset(["spoke", "egress", "inspection"])

  transit_gateway_id = aws_ec2_transit_gateway.main.id

  tags = {
    Name = "${each.key}-route-table-${var.project_name}"
  }
}
