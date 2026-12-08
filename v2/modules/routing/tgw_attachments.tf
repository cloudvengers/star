# -----------------------------------------------------------------------------
# Transit Gateway 테이블 연결 및 경로 전파
# -----------------------------------------------------------------------------

# Spoke 및 공유 서비스 연결에 적용할 라우팅 테이블
resource "aws_ec2_transit_gateway_route_table_association" "spoke_table" {
  for_each = toset(["spoke_a", "spoke_b", "shared_services"])

  transit_gateway_attachment_id  = var.attachment_ids[each.key]
  transit_gateway_route_table_id = var.route_table_ids.spoke
}

# 송신 VPC 연결에 적용할 라우팅 테이블
resource "aws_ec2_transit_gateway_route_table_association" "egress" {
  transit_gateway_attachment_id  = var.attachment_ids.egress
  transit_gateway_route_table_id = var.route_table_ids.egress
}

# 방화벽 연결에 적용할 검사 라우팅 테이블
resource "aws_ec2_transit_gateway_route_table_association" "inspection" {
  transit_gateway_attachment_id  = var.firewall_attachment_id
  transit_gateway_route_table_id = var.route_table_ids.inspection
}

# Spoke·공유 서비스 CIDR의 검사 테이블 전파
resource "aws_ec2_transit_gateway_route_table_propagation" "to_inspection" {
  for_each = aws_ec2_transit_gateway_route_table_association.spoke_table

  transit_gateway_attachment_id  = each.value.transit_gateway_attachment_id
  transit_gateway_route_table_id = var.route_table_ids.inspection
}
