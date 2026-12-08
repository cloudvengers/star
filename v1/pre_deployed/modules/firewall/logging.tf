# 방화벽 흐름 로그 저장 그룹
resource "aws_cloudwatch_log_group" "firewall_flow" {
  name              = "/${var.project_name}/egress-fw/flow"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.logs_kms_key_arn

  tags = {
    Name = "firewall-flow-logs-${var.project_name}"
  }
}

# 방화벽 경보 로그 저장 그룹
resource "aws_cloudwatch_log_group" "firewall_alert" {
  name              = "/${var.project_name}/egress-fw/alert"
  retention_in_days = var.log_retention_days
  kms_key_id        = var.logs_kms_key_arn

  tags = {
    Name = "firewall-alert-logs-${var.project_name}"
  }
}

# 흐름·경보 로그 유형별 CloudWatch 전송 설정
resource "aws_networkfirewall_logging_configuration" "main" {
  firewall_arn                = aws_networkfirewall_firewall.main.arn
  enable_monitoring_dashboard = true

  logging_configuration {
    dynamic "log_destination_config" {
      for_each = {
        FLOW  = aws_cloudwatch_log_group.firewall_flow.name
        ALERT = aws_cloudwatch_log_group.firewall_alert.name
      }
      content {
        log_destination      = { logGroup = log_destination_config.value }
        log_destination_type = "CloudWatchLogs"
        log_type             = log_destination_config.key
      }
    }
  }
}
