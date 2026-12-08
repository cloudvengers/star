output "firewall_arn" {
  description = "Network Firewall ARN."
  value       = aws_networkfirewall_firewall.main.arn
}

output "firewall_tgw_attachment_id" {
  description = "Firewall Transit Gateway attachment ID."
  value       = one(aws_networkfirewall_firewall.main.firewall_status[0].transit_gateway_attachment_sync_states[*].attachment_id)
}

output "log_group_names" {
  description = "Flow, alert and TLS log group names in that order."
  value       = [local.log_group_names.flow, local.log_group_names.alert, local.log_group_names.tls]
}
