# -----------------------------------------------------------------------------
# 공유 서비스 네트워크
# -----------------------------------------------------------------------------

output "vpc_id" {
  description = "Shared services VPC ID."
  value       = aws_vpc.main.id
}

output "tgw_subnet_id" {
  description = "Transit Gateway attachment subnet ID."
  value       = aws_subnet.tgw.id
}

output "endpoint_subnet_id" {
  description = "Subnet ID for the shared endpoints."
  value       = aws_subnet.endpoint.id
}

output "endpoint_route_table_id" {
  description = "Route table ID for the endpoint subnet."
  value       = aws_route_table.endpoint.id
}

# -----------------------------------------------------------------------------
# Systems Manager 엔드포인트
# -----------------------------------------------------------------------------

output "endpoint_ids" {
  description = "VPC endpoint ID by service."
  value       = { for key, endpoint in aws_vpc_endpoint.ssm : key => endpoint.id }
}

output "endpoint_eni_ids" {
  description = "Endpoint network interface ID by service."
  value       = { for key, endpoint in aws_vpc_endpoint.ssm : key => one(endpoint.network_interface_ids) }
}
