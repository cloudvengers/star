output "firewall_arn" {
  description = "Network Firewall ARN."
  value       = aws_networkfirewall_firewall.main.arn
}

output "firewall_tgw_attachment_id" {
  description = "Transit Gateway attachment ID reported by Network Firewall."
  value       = one(aws_networkfirewall_firewall.main.firewall_status[0].transit_gateway_attachment_sync_states[*].attachment_id)
}
