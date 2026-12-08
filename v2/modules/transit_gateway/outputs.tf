output "attached_gateway_id" {
  description = "Transit Gateway ID after the egress attachment enables the firewall Availability Zone."
  value       = aws_ec2_transit_gateway_vpc_attachment.main["egress"].transit_gateway_id
}

output "attachment_ids" {
  description = "Transit Gateway VPC attachment ID by VPC key."
  value       = { for key, attachment in aws_ec2_transit_gateway_vpc_attachment.main : key => attachment.id }
}

output "route_table_ids" {
  description = "Transit Gateway route table IDs by purpose."
  value       = { for name, table in aws_ec2_transit_gateway_route_table.main : name => table.id }
}

output "transit_gateway_id" {
  description = "Transit Gateway ID."
  value       = aws_ec2_transit_gateway.main.id
}
