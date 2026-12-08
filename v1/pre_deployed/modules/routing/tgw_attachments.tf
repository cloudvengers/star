# Spoke A 연결에 적용할 라우팅 테이블
resource "aws_ec2_transit_gateway_route_table_association" "spoke_a" {
  transit_gateway_attachment_id  = var.attachment_ids.spoke_a
  transit_gateway_route_table_id = var.route_table_ids.spoke
}

# Spoke B 연결에 적용할 라우팅 테이블
resource "aws_ec2_transit_gateway_route_table_association" "spoke_b" {
  transit_gateway_attachment_id  = var.attachment_ids.spoke_b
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

# Spoke A 경로의 검사 테이블 전파
resource "aws_ec2_transit_gateway_route_table_propagation" "spoke_a_to_inspection" {
  transit_gateway_attachment_id  = var.attachment_ids.spoke_a
  transit_gateway_route_table_id = var.route_table_ids.inspection
}

# Spoke B 경로의 검사 테이블 전파
resource "aws_ec2_transit_gateway_route_table_propagation" "spoke_b_to_inspection" {
  transit_gateway_attachment_id  = var.attachment_ids.spoke_b
  transit_gateway_route_table_id = var.route_table_ids.inspection
}
