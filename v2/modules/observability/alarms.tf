# -----------------------------------------------------------------------------
# 네트워크 경보 및 알림
# -----------------------------------------------------------------------------

# 네트워크 경보와 복구 알림용 SNS 주제
resource "aws_sns_topic" "network_alarm" {
  name              = "${var.project_name}-network-alarms"
  kms_master_key_id = var.logs_kms_key_arn
}

# 프로젝트 CloudWatch 경보의 SNS 게시 권한
resource "aws_sns_topic_policy" "network_alarm" {
  arn = aws_sns_topic.network_alarm.arn
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "cloudwatch.amazonaws.com" }
      Action    = "sns:Publish"
      Resource  = aws_sns_topic.network_alarm.arn
      Condition = {
        StringEquals = { "aws:SourceAccount" = var.account_id }
        ArnLike      = { "aws:SourceArn" = "arn:${var.partition}:cloudwatch:${var.aws_region}:${var.account_id}:alarm:${var.project_name}-*" }
      }
    }]
  })
}

# 네트워크 경보 수신 이메일 구독
resource "aws_sns_topic_subscription" "network_alarm_email" {
  for_each = var.network_alarm_policy.email_subscriptions

  topic_arn = aws_sns_topic.network_alarm.arn
  protocol  = "email"
  endpoint  = each.value
}

# Transit Gateway 패킷 폐기 및 NAT 포트 할당 오류 경보
resource "aws_cloudwatch_metric_alarm" "network_count" {
  depends_on = [aws_sns_topic_policy.network_alarm]
  for_each   = merge(local.tgw_alarms, local.nat_port_alarms)

  alarm_name                = "${var.project_name}-${each.key}"
  namespace                 = each.value.namespace
  metric_name               = each.value.metric
  dimensions                = each.value.dimensions
  statistic                 = "Sum"
  comparison_operator       = each.value.policy.comparison
  threshold                 = each.value.policy.threshold
  period                    = each.value.policy.period
  evaluation_periods        = each.value.policy.evaluation_periods
  datapoints_to_alarm       = each.value.policy.datapoints_to_alarm
  treat_missing_data        = each.value.policy.missing
  alarm_actions             = setunion(each.value.policy.alarm_actions, [aws_sns_topic.network_alarm.arn])
  ok_actions                = setunion(each.value.policy.ok_actions, [aws_sns_topic.network_alarm.arn])
  insufficient_data_actions = each.value.policy.insufficient_data_actions
}

# 가용 영역별 NAT 패킷 폐기율 경보
resource "aws_cloudwatch_metric_alarm" "nat_drop_percent" {
  depends_on = [aws_sns_topic_policy.network_alarm]
  for_each   = var.network_alarm_policy.nat_zones

  alarm_name                = "${var.project_name}-drop_percent-${each.key}"
  comparison_operator       = local.nat_drop_policy.comparison
  threshold                 = local.nat_drop_policy.threshold
  evaluation_periods        = local.nat_drop_policy.evaluation_periods
  datapoints_to_alarm       = local.nat_drop_policy.datapoints_to_alarm
  treat_missing_data        = local.nat_drop_policy.missing
  alarm_actions             = setunion(local.nat_drop_policy.alarm_actions, [aws_sns_topic.network_alarm.arn])
  ok_actions                = setunion(local.nat_drop_policy.ok_actions, [aws_sns_topic.network_alarm.arn])
  insufficient_data_actions = local.nat_drop_policy.insufficient_data_actions

  metric_query {
    id          = "drop_percent"
    expression  = var.network_alarm_policy.zero_denominator == "zero" ? "IF(from_source + from_destination > 0, ${local.nat_drop_rate}, 0)" : local.nat_drop_rate
    return_data = true
  }

  dynamic "metric_query" {
    for_each = {
      dropped          = "PacketsDropCount"
      from_source      = "PacketsInFromSource"
      from_destination = "PacketsInFromDestination"
    }
    content {
      id          = metric_query.key
      return_data = false
      metric {
        namespace   = "AWS/NATGateway"
        metric_name = metric_query.value
        dimensions  = { NatGatewayId = var.nat_gateway_id, AvailabilityZone = each.key }
        period      = local.nat_drop_policy.period
        stat        = "Sum"
      }
    }
  }
}
