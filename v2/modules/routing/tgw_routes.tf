# -----------------------------------------------------------------------------
# Transit Gateway 기본 경로
# -----------------------------------------------------------------------------

# Spoke 라우팅 테이블에서 방화벽으로 향하는 기본 경로
resource "aws_ec2_transit_gateway_route" "spoke_to_inspection" {
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_attachment_id  = var.firewall_attachment_id
  transit_gateway_route_table_id = var.route_table_ids.spoke
}

# 검사 테이블에서 송신 VPC로 향하는 기본 경로
resource "aws_ec2_transit_gateway_route" "inspection_to_egress" {
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_attachment_id  = var.attachment_ids.egress
  transit_gateway_route_table_id = var.route_table_ids.inspection
}

# 송신 VPC에서 방화벽으로 돌아가는 기본 경로
resource "aws_ec2_transit_gateway_route" "egress_to_inspection" {
  destination_cidr_block         = "0.0.0.0/0"
  transit_gateway_attachment_id  = var.firewall_attachment_id
  transit_gateway_route_table_id = var.route_table_ids.egress
}
