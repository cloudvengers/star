output "config_bucket_name" {
  description = "S3 bucket receiving project AWS Config history."
  value       = aws_s3_bucket.firewall_config.bucket
}

output "network_alarm_topic_arn" {
  description = "SNS topic for network alarms and recovery notifications."
  value       = aws_sns_topic.network_alarm.arn
}
