output "kms_key_arn" {
  description = "Project network log encryption key ARN, or null for service encryption."
  value       = one(aws_kms_key.network_logs[*].arn)
}

output "reader_role_arn" {
  description = "IAM role for central read-only access to project network logs."
  value       = aws_iam_role.network_log_reader.arn
}
