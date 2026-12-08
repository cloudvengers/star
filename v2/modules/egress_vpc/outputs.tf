# -----------------------------------------------------------------------------
# 송신 VPC 및 게이트웨이
# -----------------------------------------------------------------------------

output "vpc_id" {
  description = "Egress VPC ID."
  value       = aws_vpc.main.id
}

output "internet_gateway_id" {
  description = "Internet gateway ID."
  value       = aws_internet_gateway.main.id
}

output "nat_gateway_id" {
  description = "Regional NAT gateway ID."
  value       = aws_nat_gateway.main.id
}

# -----------------------------------------------------------------------------
# 서브넷 및 라우팅
# -----------------------------------------------------------------------------

output "tgw_subnet_id" {
  description = "Transit Gateway attachment subnet ID."
  value       = aws_subnet.tgw.id
}

output "tgw_route_table_id" {
  description = "Transit Gateway subnet route table ID."
  value       = aws_route_table.tgw.id
}

output "nat_route_table_id" {
  description = "Regional NAT gateway route table ID."
  value       = aws_nat_gateway.main.route_table_id
}
