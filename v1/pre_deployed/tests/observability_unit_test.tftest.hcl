mock_provider "aws" {
  mock_resource "aws_iam_role" {
    override_during = plan
    defaults        = { arn = "arn:aws:iam::111111111111:role/mock-flow" }
  }

  mock_resource "aws_sns_topic" {
    override_during = plan
    defaults        = { arn = "arn:aws:sns:us-west-2:111111111111:mock-network-alarms" }
  }

  mock_resource "aws_ec2_network_insights_path" {
    override_during = plan
    defaults        = { id = "nip-00000000000000001" }
  }

  mock_resource "aws_ec2_network_insights_analysis" {
    override_during = plan
    defaults        = { status = "succeeded", path_found = true }
  }

  mock_resource "aws_kms_key" {
    override_during = plan
    defaults        = { arn = "arn:aws:kms:us-west-2:111111111111:key/11111111-2222-3333-4444-555555555555" }
  }
}

variables {
  project_name        = "mock-network"
  account_id          = "111111111111"
  partition           = "aws"
  aws_region          = "us-west-2"
  log_reader_actions  = ["logs:GetLogEvents", "logs:FilterLogEvents"]
  logs_kms_key_arn    = "arn:aws:kms:us-west-2:111111111111:key/11111111-2222-3333-4444-555555555555"
  nat_gateway_id      = "nat-00000000000000001"
  nat_eni_id          = "eni-00000000000000001"
  observation_tgw_ids = { gateway = "tgw-00000000000000001" }
  flow_user_ids       = { "vpc.spoke_a" = "vpc-00000000000000001", "vpc.spoke_b" = "vpc-00000000000000002", "vpc.egress" = "vpc-00000000000000003" }
  analysis_endpoints  = { "instance.spoke_a" = "i-00000000000000001", "endpoint.spoke_a.ssm" = "vpce-00000000000000001" }
  network_analysis_paths = {
    ssm = { source = "instance.spoke_a", destination = "endpoint.spoke_a.ssm", protocol = "tcp", destination_port = 443, expected_reachable = true }
  }
  network_flow_logs = {
    groups            = { "/mock/nat" = 7, "/mock/network" = 30 }
    reader_role_names = []
    tgw               = { gateway = "/mock/network" }
    zonal_nat         = { log_group = "/mock/nat", traffic_type = "ALL" }
    user              = { for key in ["vpc.spoke_a", "vpc.spoke_b", "vpc.egress"] : key => { log_group = "/mock/network", traffic_type = "ALL" } }
  }
  network_alarm_policy = {
    tgw_targets         = ["gateway"]
    zero_denominator    = "missing"
    email_subscriptions = ["alerts@example.test"]
    alarms = { for name, threshold in { no_route = 0, blackhole = 0, port_allocation = 0, drop_percent = 0.01 } : name => {
      threshold = threshold, comparison = "GreaterThanThreshold", period = 60, evaluation_periods = 3, datapoints_to_alarm = 2,
      missing   = "notBreaching", alarm_actions = [], ok_actions = [], insufficient_data_actions = []
    } }
  }
}

run "network_observation" {
  command = plan

  module {
    source = "./modules/observability"
  }

  override_resource {
    target          = aws_cloudwatch_log_group.network_flow["/mock/nat"]
    override_during = plan
    values          = { arn = "arn:aws:logs:us-west-2:111111111111:log-group:/mock/nat" }
  }

  override_resource {
    target          = aws_cloudwatch_log_group.network_flow["/mock/network"]
    override_during = plan
    values          = { arn = "arn:aws:logs:us-west-2:111111111111:log-group:/mock/network" }
  }

  assert {
    condition = (
      aws_flow_log.zonal_nat.eni_id == var.nat_eni_id && aws_flow_log.zonal_nat.regional_nat_gateway_id == null &&
      aws_flow_log.zonal_nat.traffic_type == "ALL" && aws_flow_log.zonal_nat.log_destination == aws_cloudwatch_log_group.network_flow["/mock/nat"].arn &&
      length(setsubtract(["$${interface-id}", "$${pkt-srcaddr}", "$${pkt-dstaddr}", "$${srcaddr}", "$${dstaddr}", "$${flow-direction}"], split(" ", aws_flow_log.zonal_nat.log_format))) == 0 &&
      aws_flow_log.tgw["gateway"].transit_gateway_id == var.observation_tgw_ids.gateway && aws_flow_log.tgw["gateway"].max_aggregation_interval == 60 &&
      aws_flow_log.tgw["gateway"].traffic_type == null && aws_flow_log.tgw["gateway"].log_destination == aws_cloudwatch_log_group.network_flow["/mock/network"].arn &&
      toset(keys(aws_flow_log.user)) == toset(keys(var.flow_user_ids)) && alltrue([for key, log in aws_flow_log.user :
        log.traffic_type == "ALL" && log.vpc_id == var.flow_user_ids[key] && log.log_destination == aws_cloudwatch_log_group.network_flow["/mock/network"].arn
      ])
    )
    error_message = "The NAT must log its interface and original packet addresses. The gateway and each VPC must log to their selected groups."
  }

  assert {
    condition = (
      aws_cloudwatch_log_group.network_flow["/mock/nat"].retention_in_days == 7 && aws_cloudwatch_log_group.network_flow["/mock/network"].retention_in_days == 30 &&
      alltrue([for group in aws_cloudwatch_log_group.network_flow : group.kms_key_id == var.logs_kms_key_arn]) &&
      alltrue([for log in concat(values(aws_flow_log.user), values(aws_flow_log.tgw), [aws_flow_log.zonal_nat]) :
        log.log_destination_type == "cloud-watch-logs" && log.iam_role_arn == aws_iam_role.network_flow.arn
      ]) &&
      jsondecode(aws_iam_role.network_flow.assume_role_policy).Statement[0].Principal.Service == "vpc-flow-logs.amazonaws.com" &&
      jsondecode(aws_iam_role.network_flow.assume_role_policy).Statement[0].Condition.StringEquals["aws:SourceAccount"] == var.account_id &&
      jsondecode(aws_iam_role.network_flow.assume_role_policy).Statement[0].Condition.ArnLike["aws:SourceArn"] == "arn:aws:ec2:us-west-2:111111111111:vpc-flow-log/*" &&
      toset(jsondecode(aws_iam_role_policy.network_flow_publish.policy).Statement[1].Resource) == toset(flatten([for group in aws_cloudwatch_log_group.network_flow : [group.arn, "${group.arn}:*"]]))
    )
    error_message = "Flow logs must retain the selected periods, share the project key, and use a delivery role restricted to this account and these log groups."
  }

  assert {
    condition = (
      length(aws_cloudwatch_metric_alarm.network_count) == 3 &&
      aws_cloudwatch_metric_alarm.network_count["port_allocation"].metric_name == "ErrorPortAllocation" &&
      aws_cloudwatch_metric_alarm.network_count["port_allocation"].namespace == "AWS/NATGateway" &&
      aws_cloudwatch_metric_alarm.network_count["port_allocation"].dimensions == tomap({ NatGatewayId = var.nat_gateway_id }) &&
      alltrue([for key, metric in { no_route = "PacketDropCountNoRoute", blackhole = "PacketDropCountBlackhole" } :
        aws_cloudwatch_metric_alarm.network_count["${key}-gateway"].metric_name == metric &&
        aws_cloudwatch_metric_alarm.network_count["${key}-gateway"].namespace == "AWS/TransitGateway" &&
        aws_cloudwatch_metric_alarm.network_count["${key}-gateway"].dimensions == tomap({ TransitGateway = var.observation_tgw_ids.gateway })
      ]) && alltrue([for alarm in aws_cloudwatch_metric_alarm.network_count : alarm.statistic == "Sum" && alarm.period == 60 && alarm.threshold == 0])
    )
    error_message = "TGW count alarms must identify the gateway and loss reason. The zonal NAT port allocation count must use only NatGatewayId."
  }

  assert {
    condition = (
      one([for q in aws_cloudwatch_metric_alarm.nat_drop_percent.metric_query : q.expression if q.return_data]) == "100 * dropped / (from_source + from_destination)" &&
      { for q in aws_cloudwatch_metric_alarm.nat_drop_percent.metric_query : q.id => one(q.metric).metric_name if !q.return_data } == {
        dropped = "PacketsDropCount", from_source = "PacketsInFromSource", from_destination = "PacketsInFromDestination"
        } && alltrue([for q in aws_cloudwatch_metric_alarm.nat_drop_percent.metric_query :
          one(q.metric).namespace == "AWS/NATGateway" && one(q.metric).stat == "Sum" && one(q.metric).period == 60 &&
          one(q.metric).dimensions == tomap({ NatGatewayId = var.nat_gateway_id }) if !q.return_data
      ]) && aws_cloudwatch_metric_alarm.nat_drop_percent.threshold == 0.01
    )
    error_message = "The NAT percentage must divide dropped packets by both incoming packet counts. All three series must use the zonal NAT ID alone."
  }

  assert {
    condition = (
      alltrue([for alarm in concat(values(aws_cloudwatch_metric_alarm.network_count), [aws_cloudwatch_metric_alarm.nat_drop_percent]) :
        alarm.comparison_operator == "GreaterThanThreshold" && alarm.evaluation_periods == 3 && alarm.datapoints_to_alarm == 2 && alarm.treat_missing_data == "notBreaching" &&
        alarm.alarm_actions == toset([output.network_alarm_topic_arn]) && alarm.ok_actions == toset([output.network_alarm_topic_arn])
      ]) && aws_sns_topic.network_alarm.kms_master_key_id == var.logs_kms_key_arn &&
      aws_sns_topic_subscription.network_alarm_email["alerts@example.test"].protocol == "email" &&
      aws_sns_topic_subscription.network_alarm_email["alerts@example.test"].endpoint == "alerts@example.test" &&
      aws_sns_topic_subscription.network_alarm_email["alerts@example.test"].topic_arn == output.network_alarm_topic_arn &&
      jsondecode(aws_sns_topic_policy.network_alarm.policy).Statement[0].Condition.StringEquals["aws:SourceAccount"] == var.account_id
    )
    error_message = "All four alarms must use the configured two-of-three policy and notify the encrypted topic on alarm and recovery. Explicit email subscriptions must use that topic."
  }

  assert {
    condition = (
      aws_ec2_network_insights_path.network["ssm"].source == "i-00000000000000001" && aws_ec2_network_insights_path.network["ssm"].destination == "vpce-00000000000000001" &&
      aws_ec2_network_insights_path.network["ssm"].protocol == "tcp" && aws_ec2_network_insights_path.network["ssm"].destination_port == 443 &&
      aws_ec2_network_insights_analysis.network["ssm"].network_insights_path_id == aws_ec2_network_insights_path.network["ssm"].id
    )
    error_message = "Reachability Analyzer must use the instance and endpoint selected for the local HTTPS path."
  }
}

run "reject_unexpected_path_result" {
  command = plan

  module {
    source = "./modules/observability"
  }

  override_resource {
    target          = aws_ec2_network_insights_analysis.network["ssm"]
    override_during = plan
    values          = { status = "succeeded", path_found = false }
  }

  expect_failures = [aws_ec2_network_insights_analysis.network["ssm"]]
}

run "log_access_scope" {
  command = plan

  module {
    source = "./modules/log_centralization"
  }

  variables {
    network_log_centralization = { encryption = "CUSTOMER_MANAGED", reader_role_names = [] }
    log_group_names            = ["/mock/nat", "/mock/egress-fw/alert"]
    reader_principal_arn       = "arn:aws:iam::111111111111:role/test-deployer"
  }

  assert {
    condition = (
      one(aws_kms_key.network_logs).enable_key_rotation && output.kms_key_arn == var.logs_kms_key_arn &&
      jsondecode(aws_iam_role.network_log_reader.assume_role_policy).Statement[0].Principal.AWS == var.reader_principal_arn &&
      toset(jsondecode(aws_iam_role_policy.network_log_reader.policy).Statement[1].Action) == toset(var.log_reader_actions) &&
      toset(jsondecode(aws_iam_role_policy.network_log_reader.policy).Statement[1].Resource) == toset(flatten([for group in var.log_group_names :
        ["arn:aws:logs:us-west-2:111111111111:log-group:${group}", "arn:aws:logs:us-west-2:111111111111:log-group:${group}:*"]
      ])) &&
      jsondecode(aws_iam_role_policy.network_log_reader.policy).Statement[2].Resource == output.kms_key_arn &&
      jsondecode(aws_iam_role_policy.network_log_reader.policy).Statement[2].Condition.StringEquals["kms:ViaService"] == "logs.us-west-2.amazonaws.com" &&
      toset(jsondecode(one(aws_kms_key.network_logs).policy).Statement[1].Condition.ArnEquals["kms:EncryptionContext:aws:logs:arn"]) == toset([for group in var.log_group_names :
        "arn:aws:logs:us-west-2:111111111111:log-group:${group}"
      ]) &&
      jsondecode(one(aws_kms_key.network_logs).policy).Statement[2].Principal.Service == "cloudwatch.amazonaws.com" &&
      jsondecode(one(aws_kms_key.network_logs).policy).Statement[2].Condition.StringEquals["aws:SourceAccount"] == var.account_id &&
      jsondecode(one(aws_kms_key.network_logs).policy).Statement[2].Condition.ArnLike["aws:SourceArn"] == "arn:aws:cloudwatch:us-west-2:111111111111:alarm:mock-network-*"
    )
    error_message = "The reader must access only the selected project groups and key. The rotating key must scope Logs encryption and CloudWatch alarm access to this project."
  }
}
