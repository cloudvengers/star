output "transit_gateway_id" {
  description = "Transit Gateway ID"
  value       = module.transit_gateway.transit_gateway_id
}

output "spoke_a_instance_id" {
  description = "Spoke A EC2 Instance ID"
  value       = module.spoke["spoke_a"].instance_id
}

output "spoke_b_instance_id" {
  description = "Spoke B EC2 Instance ID"
  value       = module.spoke["spoke_b"].instance_id
}

output "spoke_a_security_group_id" {
  description = "Spoke A Security Group ID"
  value       = module.spoke["spoke_a"].security_group_id
}

output "spoke_b_security_group_id" {
  description = "Spoke B Security Group ID"
  value       = module.spoke["spoke_b"].security_group_id
}

output "egress_tgw_route_table_id" {
  description = "Egress TGW Subnet Route Table ID"
  value       = module.egress_vpc.tgw_route_table_id
}

output "egress_public_route_table_id" {
  description = "Egress Public Subnet Route Table ID"
  value       = module.egress_vpc.public_route_table_id
}

output "tgw_egress_route_table_id" {
  description = "TGW Egress Route Table ID"
  value       = module.transit_gateway.route_table_ids.egress
}

output "egress_vpc_attachment_id" {
  description = "Egress VPC TGW Attachment ID"
  value       = module.transit_gateway.attachment_ids.egress
}

output "firewall_arn" {
  description = "Network Firewall ARN"
  value       = module.firewall.firewall_arn
}

output "firewall_tgw_attachment_id" {
  description = "Firewall Transit Gateway Attachment ID"
  value       = module.firewall.firewall_tgw_attachment_id
}

output "network_alarm_topic_arn" {
  description = "SNS topic used for network alarms and recovery notifications."
  value       = module.observability.network_alarm_topic_arn
}

output "network_log_group_names" {
  description = "Project log groups available through the central log reader role."
  value       = local.project_log_group_names
}

output "network_log_reader_role_arn" {
  description = "Read-only role for the project's network and firewall logs."
  value       = module.log_centralization.reader_role_arn
}

output "network_logs_kms_key_arn" {
  description = "Customer-managed KMS key encrypting project network logs and alarms."
  value       = module.log_centralization.kms_key_arn
}

output "spoke_ssm_endpoint_eni_ids" {
  description = "Local SSM endpoint interfaces by spoke and service for filtering VPC Flow Logs."
  value       = { for name, spoke in module.spoke : name => spoke.endpoint_eni_ids }
}
