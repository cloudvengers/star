locals {
  flow_log_arns    = [for group in aws_cloudwatch_log_group.network_flow : group.arn]
  flow_access_arns = flatten([for arn in local.flow_log_arns : [arn, "${arn}:*"]])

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

  nat_port_alarm = {
    port_allocation = {
      policy     = var.network_alarm_policy.alarms["port_allocation"]
      namespace  = "AWS/NATGateway"
      metric     = "ErrorPortAllocation"
      dimensions = { NatGatewayId = var.nat_gateway_id }
    }
  }
  nat_drop_policy = var.network_alarm_policy.alarms["drop_percent"]
  nat_drop_rate   = "100 * dropped / (from_source + from_destination)"
}
