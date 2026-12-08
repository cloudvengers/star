# -----------------------------------------------------------------------------
# 워크로드 인스턴스
# -----------------------------------------------------------------------------

output "instance_id" {
  description = "Spoke instance ID."
  value       = aws_instance.main.id
}

output "instance_eni_id" {
  description = "Primary network interface ID of the instance."
  value       = aws_instance.main.primary_network_interface_id
}

output "security_group_id" {
  description = "Instance security group ID."
  value       = aws_security_group.main.id
}

# -----------------------------------------------------------------------------
# Spoke 네트워크
# -----------------------------------------------------------------------------

output "vpc_id" {
  description = "Spoke VPC ID."
  value       = aws_vpc.main.id
}

output "workload_subnet_id" {
  description = "Workload subnet ID."
  value       = aws_subnet.workload.id
}

output "workload_route_table_id" {
  description = "Workload subnet route table ID."
  value       = aws_route_table.workload.id
}

output "tgw_subnet_id" {
  description = "Transit Gateway attachment subnet ID."
  value       = aws_subnet.tgw.id
}
