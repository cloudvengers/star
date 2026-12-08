output "internet_gateway_id" {
  description = "Internet gateway ID."
  value       = aws_internet_gateway.main.id
}

output "nat_eni_id" {
  description = "Network interface ID of the zonal NAT gateway."
  value       = aws_nat_gateway.main.network_interface_id
}

output "nat_gateway_id" {
  description = "Zonal NAT gateway ID."
  value       = aws_nat_gateway.main.id
}

output "public_route_table_id" {
  description = "Route table ID for the public NAT subnet."
  value       = aws_route_table.public.id
}

output "public_subnet_id" {
  description = "Public NAT subnet ID."
  value       = aws_subnet.public.id
}

output "tgw_route_table_id" {
  description = "Transit Gateway subnet route table ID."
  value       = aws_route_table.tgw.id
}

output "tgw_subnet_id" {
  description = "Transit Gateway attachment subnet ID."
  value       = aws_subnet.tgw.id
}

output "vpc_id" {
  description = "Egress VPC ID."
  value       = aws_vpc.main.id
}
