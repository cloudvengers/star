# -----------------------------------------------------------------------------
# Transit Gateway 및 VPC 연결
# -----------------------------------------------------------------------------

# Spoke·공유 서비스·송신 VPC 연결용 Transit Gateway
resource "aws_ec2_transit_gateway" "main" {
  amazon_side_asn                 = 65000
  auto_accept_shared_attachments  = "disable"
  default_route_table_association = "disable"
  default_route_table_propagation = "disable"
  dns_support                     = "enable"
  vpn_ecmp_support                = "enable"

  tags = {
    Name = "tgw-${var.project_name}"
  }
}

# VPC별 Transit Gateway 연결과 송신 VPC의 어플라이언스 모드
resource "aws_ec2_transit_gateway_vpc_attachment" "main" {
  for_each = var.vpc_attachments

  subnet_ids             = [each.value.subnet_id]
  transit_gateway_id     = aws_ec2_transit_gateway.main.id
  vpc_id                 = each.value.vpc_id
  appliance_mode_support = each.key == "egress" ? "enable" : null

  tags = {
    Name = "${replace(each.key, "_", "-")}-attach-${var.project_name}"
  }
}
