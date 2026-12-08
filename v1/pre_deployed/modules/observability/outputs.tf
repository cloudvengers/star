output "network_alarm_topic_arn" {
  description = "SNS topic for network alarms and recovery notifications."
  value       = aws_sns_topic.network_alarm.arn
}
