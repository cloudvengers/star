# -----------------------------------------------------------------------------
# VPC 라우팅
# -----------------------------------------------------------------------------

# 송신 NAT에서 각 Spoke로 돌아가는 경로
resource "aws_route" "egress_nat_to_spoke" {
  for_each = var.spoke_cidrs

  route_table_id         = var.nat_route_table_id
  destination_cidr_block = each.value
  transit_gateway_id     = var.transit_gateway_id
}

# 공유 엔드포인트에서 각 Spoke로 돌아가는 경로
resource "aws_route" "shared_services_to_spoke" {
  for_each = var.spoke_cidrs

  route_table_id         = var.endpoint_route_table_id
  destination_cidr_block = each.value
  transit_gateway_id     = var.transit_gateway_id
}

# Spoke 워크로드 서브넷에서 Transit Gateway로 향하는 기본 경로
resource "aws_route" "spoke_default" {
  for_each = var.workload_route_table_ids

  route_table_id         = each.value
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = var.transit_gateway_id
}
