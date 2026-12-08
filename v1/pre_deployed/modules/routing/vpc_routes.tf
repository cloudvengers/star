# 퍼블릭 서브넷에서 각 Spoke로 돌아가는 경로
resource "aws_route" "egress_public_to_spoke" {
  for_each = var.spoke_cidrs

  route_table_id         = var.public_route_table_id
  destination_cidr_block = each.value
  transit_gateway_id     = var.attached_gateway_ids.egress
}

# Spoke 워크로드에서 Transit Gateway로 향하는 기본 경로
resource "aws_route" "spoke_default" {
  for_each = var.workload_route_table_ids

  route_table_id         = each.value
  destination_cidr_block = "0.0.0.0/0"
  transit_gateway_id     = var.attached_gateway_ids[each.key]
}
