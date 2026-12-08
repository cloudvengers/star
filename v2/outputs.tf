# -----------------------------------------------------------------------------
# 배포 계정
# -----------------------------------------------------------------------------

output "deployment_account_id" {
  description = "AWS account ID for this deployment."
  value       = data.aws_caller_identity.observability.account_id
}

# -----------------------------------------------------------------------------
# Spoke 인스턴스 및 보안 그룹
# -----------------------------------------------------------------------------

output "spoke_a_instance_id" {
  description = "Spoke A EC2 Instance ID"
  value       = module.spoke["spoke_a"].instance_id
}

output "spoke_a_security_group_id" {
  description = "Spoke A Security Group ID"
  value       = module.spoke["spoke_a"].security_group_id
}

output "spoke_b_instance_id" {
  description = "Spoke B EC2 Instance ID"
  value       = module.spoke["spoke_b"].instance_id
}

output "spoke_b_security_group_id" {
  description = "Spoke B Security Group ID"
  value       = module.spoke["spoke_b"].security_group_id
}

# -----------------------------------------------------------------------------
# 송신 VPC 및 Transit Gateway
# -----------------------------------------------------------------------------

output "egress_nat_route_table_id" {
  description = "Route table ID of the egress Regional NAT Gateway"
  value       = module.egress_vpc.nat_route_table_id
}

output "egress_tgw_route_table_id" {
  description = "Egress TGW Subnet Route Table ID"
  value       = module.egress_vpc.tgw_route_table_id
}

output "egress_vpc_attachment_id" {
  description = "Egress VPC TGW Attachment ID"
  value       = module.transit_gateway.attachment_ids.egress
}

output "transit_gateway_id" {
  description = "Transit Gateway ID"
  value       = module.transit_gateway.transit_gateway_id
}

output "tgw_egress_route_table_id" {
  description = "TGW Egress Route Table ID"
  value       = module.transit_gateway.route_table_ids.egress
}

# -----------------------------------------------------------------------------
# 방화벽 및 인증서
# -----------------------------------------------------------------------------

output "firewall_arn" {
  description = "Network Firewall ARN"
  value       = module.firewall.firewall_arn
}

output "firewall_tgw_attachment_id" {
  description = "Firewall Transit Gateway Attachment ID"
  value       = module.firewall.firewall_tgw_attachment_id
}

output "firewall_ca_certificate_arn" {
  description = "ACM ARN of the Terraform-managed TLS inspection CA."
  value       = module.firewall_ca.certificate_arn
}

output "firewall_ca_certificate_pem" {
  description = "Public CA certificate trusted by the spoke instances for TLS inspection."
  value       = module.firewall_ca.certificate_pem
}

# -----------------------------------------------------------------------------
# 구성 기록·로그·경보
# -----------------------------------------------------------------------------

output "firewall_config_bucket_name" {
  description = "S3 bucket receiving AWS Config history."
  value       = module.observability.config_bucket_name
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

output "network_alarm_topic_arn" {
  description = "SNS topic used for network alarms and recovery notifications."
  value       = module.observability.network_alarm_topic_arn
}
