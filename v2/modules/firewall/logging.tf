# -----------------------------------------------------------------------------
# 방화벽 로그
# -----------------------------------------------------------------------------

# 방화벽 흐름·경보·TLS 로그별 CloudWatch 로그 그룹
resource "aws_cloudwatch_log_group" "firewall" {
  for_each = local.log_group_names

  kms_key_id        = var.logs_kms_key_arn
  name              = each.value
  retention_in_days = each.key == "tls" ? var.firewall_tls_log_retention_days : var.log_retention_days

  tags = {
    Name = "firewall-${each.key}-logs-${var.project_name}"
  }
}

# 방화벽 로그 유형별 CloudWatch 전송 대상
resource "aws_networkfirewall_logging_configuration" "main" {
  firewall_arn                = aws_networkfirewall_firewall.main.arn
  enable_monitoring_dashboard = true

  logging_configuration {
    dynamic "log_destination_config" {
      for_each = aws_cloudwatch_log_group.firewall
      content {
        log_destination      = { logGroup = log_destination_config.value.name }
        log_destination_type = "CloudWatchLogs"
        log_type             = upper(log_destination_config.key)
      }
    }
  }
}
