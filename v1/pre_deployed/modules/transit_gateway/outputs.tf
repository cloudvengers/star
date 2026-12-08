output "attached_gateway_ids" {
  description = "Transit Gateway ID from each VPC attachment, keyed by VPC, for resources that require the attachment."
  value       = { for key, attachment in aws_ec2_transit_gateway_vpc_attachment.main : key => attachment.transit_gateway_id }
}

output "attachment_ids" {
  description = "Transit Gateway VPC attachment ID by VPC key."
  value       = { for key, attachment in aws_ec2_transit_gateway_vpc_attachment.main : key => attachment.id }
}

output "route_table_ids" {
  description = "Transit Gateway route table IDs by purpose."
  value = {
    spoke      = aws_ec2_transit_gateway_route_table.spoke.id
    egress     = aws_ec2_transit_gateway_route_table.egress.id
    inspection = aws_ec2_transit_gateway_route_table.inspection.id
  }
}

output "transit_gateway_id" {
  description = "Transit Gateway ID."
  value       = aws_ec2_transit_gateway.main.id
}
