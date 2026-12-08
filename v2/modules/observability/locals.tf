# -----------------------------------------------------------------------------
# 흐름 로그 접근 권한
# -----------------------------------------------------------------------------

locals {
  flow_log_arns = [for group in aws_cloudwatch_log_group.network_flow : group.arn]

  flow_access_arns = flatten([for arn in local.flow_log_arns : [arn, "${arn}:*"]])
}

# -----------------------------------------------------------------------------
# Transit Gateway 및 NAT 경보
# -----------------------------------------------------------------------------

locals {
  tgw_alarm_metrics = {
    no_route  = "PacketDropCountNoRoute"
    blackhole = "PacketDropCountBlackhole"
  }

  tgw_alarms = merge([for target in var.network_alarm_policy.tgw_targets : {
    for name, metric in local.tgw_alarm_metrics : "${name}-${target}" => {
      policy     = var.network_alarm_policy.alarms[name]
      namespace  = "AWS/TransitGateway"
      metric     = metric
      dimensions = { (target == "gateway" ? "TransitGateway" : "TransitGatewayAttachment") = var.observation_tgw_ids[target] }
    }
  }]...)

  nat_port_alarms = {
    for zone in var.network_alarm_policy.nat_zones : "port_allocation-${zone}" => {
      policy     = var.network_alarm_policy.alarms["port_allocation"]
      namespace  = "AWS/NATGateway"
      metric     = "ErrorPortAllocation"
      dimensions = { NatGatewayId = var.nat_gateway_id, AvailabilityZone = zone }
    }
  }

  nat_drop_policy = var.network_alarm_policy.alarms["drop_percent"]

  nat_drop_rate = "100 * dropped / (from_source + from_destination)"
}

# -----------------------------------------------------------------------------
# AWS Config 전송 권한
# -----------------------------------------------------------------------------

locals {
  config_delivery_prefix = "${aws_s3_bucket.firewall_config.arn}/AWSLogs/${var.account_id}/Config/*"

  config_conditions = {
    StringEquals = { "aws:SourceAccount" = var.account_id }
    ArnLike      = { "aws:SourceArn" = "arn:${var.partition}:config:${var.aws_region}:${var.account_id}:*" }
  }
}
