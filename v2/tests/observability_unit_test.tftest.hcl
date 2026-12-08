mock_provider "aws" {
  mock_resource "aws_ec2_network_insights_analysis" {
    override_during = plan
    defaults        = { status = "succeeded", path_found = true }
  }

  mock_resource "aws_ec2_network_insights_path" {
    override_during = plan
    defaults        = { id = "nip-00000000000000003" }
  }

  mock_resource "aws_s3_bucket" {
    override_during = plan
    defaults        = { arn = "arn:aws:s3:::mock-network-firewall-config-test" }
  }

  mock_resource "aws_sns_topic" {
    override_during = plan
    defaults        = { arn = "arn:aws:sns:ap-northeast-2:111111111111:mock-network-network-alarms" }
  }
}

run "network_observation_plan" {
  command = plan

  module {
    source = "./modules/observability"
  }

  variables {
    account_id          = "111111111111"
    partition           = "aws"
    analysis_endpoints  = { "instance.spoke_a" = "i-00000000000000004", "endpoint.ssm" = "vpce-00000000000000005" }
    flow_user_ids       = { "vpc.spoke_a" = "vpc-00000000000000007" }
    observation_tgw_ids = { gateway = "tgw-00000000000000001" }
    nat_gateway_id      = "nat-00000000000000002"
    log_reader_actions  = ["logs:GetLogEvents"]
    logs_kms_key_arn    = "arn:aws:kms:ap-northeast-2:111111111111:key/11111111-2222-3333-4444-555555555555"
    project_name        = "mock-network"
    aws_region          = "ap-northeast-2"
  }

  override_resource {
    target          = aws_cloudwatch_log_group.network_flow["/mock/network/flows"]
    override_during = plan
    values          = { arn = "arn:aws:logs:ap-northeast-2:111111111111:log-group:/mock/network/flows" }
  }

  override_resource {
    target          = aws_iam_role.network_flow
    override_during = plan
    values          = { arn = "arn:aws:iam::111111111111:role/mock-flow" }
  }

  assert {
    condition = (
      aws_flow_log.tgw["gateway"].transit_gateway_id == "tgw-00000000000000001" &&
      aws_flow_log.tgw["gateway"].max_aggregation_interval == 60 &&
      aws_flow_log.tgw["gateway"].traffic_type == null &&
      aws_flow_log.regional_nat.regional_nat_gateway_id == "nat-00000000000000002" &&
      strcontains(aws_flow_log.regional_nat.log_format, "$${resource-id} $${srcaddr} $${dstaddr} $${pkt-srcaddr} $${pkt-dstaddr}") &&
      aws_flow_log.user["vpc.spoke_a"].vpc_id == "vpc-00000000000000007" &&
      aws_flow_log.user["vpc.spoke_a"].traffic_type == "ALL" &&
      aws_cloudwatch_log_group.network_flow["/mock/network/flows"].retention_in_days == 7 &&
      alltrue([for log in [aws_flow_log.tgw["gateway"], aws_flow_log.regional_nat, aws_flow_log.user["vpc.spoke_a"]] :
        log.log_destination == aws_cloudwatch_log_group.network_flow["/mock/network/flows"].arn &&
        log.iam_role_arn == "arn:aws:iam::111111111111:role/mock-flow"
      ]) &&
      jsondecode(aws_iam_role.network_flow.assume_role_policy).Statement[0].Condition.StringEquals["aws:SourceAccount"] == "111111111111"
    )
    error_message = "Each flow log must target its selected resource and group, use the delivery role, and capture the fields appropriate for its resource type."
  }

  assert {
    condition = (
      length(aws_iam_role.firewall_config) == 1 && length(aws_iam_service_linked_role.firewall_config) == 0 &&
      aws_config_delivery_channel.firewall.s3_bucket_name == var.firewall_config.bucket_name &&
      aws_config_configuration_recorder_status.firewall.is_enabled &&
      aws_config_configuration_recorder_status.firewall.name == aws_config_configuration_recorder.firewall.name &&
      contains(one(aws_config_configuration_recorder.firewall.recording_group).resource_types, "AWS::NetworkFirewall::Firewall") &&
      one(aws_config_config_rule.firewall_logging.source).source_identifier == "NETFW_LOGGING_ENABLED" &&
      jsondecode(aws_config_config_rule.firewall_logging.input_parameters).logType == "both" &&
      one(aws_config_config_rule.firewall_deletion_protection.source).source_identifier == "NETFW_DELETION_PROTECTION_ENABLED"
    )
    error_message = "Expected an enabled firewall recorder, the configured S3 bucket, and checks for logging and deletion protection."
  }

  assert {
    condition = (
      aws_cloudwatch_metric_alarm.network_count["no_route-gateway"].metric_name == "PacketDropCountNoRoute" &&
      aws_cloudwatch_metric_alarm.network_count["blackhole-gateway"].metric_name == "PacketDropCountBlackhole" &&
      aws_cloudwatch_metric_alarm.network_count["no_route-gateway"].dimensions["TransitGateway"] == "tgw-00000000000000001" &&
      aws_cloudwatch_metric_alarm.network_count["port_allocation-ap-northeast-2a"].dimensions == tomap({
        NatGatewayId = "nat-00000000000000002", AvailabilityZone = "ap-northeast-2a"
      }) &&
      alltrue([for alarm in aws_cloudwatch_metric_alarm.network_count : alarm.statistic == "Sum" && alarm.period == 60 && alarm.threshold == 2])
    )
    error_message = "Unexpected metric, dimension, period or threshold for a TGW or NAT count alarm."
  }

  assert {
    condition = (
      one([for q in aws_cloudwatch_metric_alarm.nat_drop_percent["ap-northeast-2a"].metric_query : q.expression if q.return_data]) == "100 * dropped / (from_source + from_destination)" &&
      toset([for q in aws_cloudwatch_metric_alarm.nat_drop_percent["ap-northeast-2a"].metric_query : one(q.metric).metric_name if !q.return_data]) == toset(["PacketsDropCount", "PacketsInFromSource", "PacketsInFromDestination"]) &&
      aws_cloudwatch_metric_alarm.nat_drop_percent["ap-northeast-2a"].evaluation_periods == 2 &&
      aws_cloudwatch_metric_alarm.nat_drop_percent["ap-northeast-2a"].datapoints_to_alarm == 1 &&
      aws_cloudwatch_metric_alarm.nat_drop_percent["ap-northeast-2a"].treat_missing_data == "missing"
    )
    error_message = "Unexpected NAT drop-rate expression, packet metrics or evaluation policy."
  }

  assert {
    condition = (
      aws_ec2_network_insights_path.network["ssm"].source == "i-00000000000000004" &&
      aws_ec2_network_insights_path.network["ssm"].destination == "vpce-00000000000000005" &&
      aws_ec2_network_insights_path.network["ssm"].protocol == "tcp" &&
      aws_ec2_network_insights_path.network["ssm"].destination_port == 443 &&
      aws_ec2_network_insights_analysis.network["ssm"].network_insights_path_id == "nip-00000000000000003"
    )
    error_message = "The analysis must reference the selected instance-to-SSM TCP path."
  }

  assert {
    condition = (
      aws_cloudwatch_log_group.network_flow["/mock/network/flows"].kms_key_id == var.logs_kms_key_arn &&
      jsondecode(aws_iam_role_policy.network_flow_read["mock-flow-reader"].policy).Statement[1].Resource == var.logs_kms_key_arn &&
      aws_sns_topic.network_alarm.kms_master_key_id == var.logs_kms_key_arn &&
      aws_sns_topic_subscription.network_alarm_email["alerts@example.test"].endpoint == "alerts@example.test" &&
      jsondecode(aws_sns_topic_policy.network_alarm.policy).Statement[0].Condition.StringEquals["aws:SourceAccount"] == var.account_id &&
      alltrue([for alarm in values(aws_cloudwatch_metric_alarm.network_count) :
        contains(alarm.alarm_actions, aws_sns_topic.network_alarm.arn) && contains(alarm.ok_actions, aws_sns_topic.network_alarm.arn)
      ]) &&
      contains(aws_cloudwatch_metric_alarm.nat_drop_percent["ap-northeast-2a"].alarm_actions, aws_sns_topic.network_alarm.arn) &&
      contains(aws_cloudwatch_metric_alarm.nat_drop_percent["ap-northeast-2a"].ok_actions, aws_sns_topic.network_alarm.arn)
    )
    error_message = "Network logs and notifications must use the project key, and every alarm must notify the email topic on alarm and recovery."
  }
}

run "service_linked_recorder" {
  command = plan

  module {
    source = "./modules/observability"
  }

  variables {
    account_id          = "111111111111"
    partition           = "aws"
    analysis_endpoints  = { "instance.spoke_a" = "i-00000000000000004", "endpoint.ssm" = "vpce-00000000000000005" }
    flow_user_ids       = { "vpc.spoke_a" = "vpc-00000000000000007" }
    observation_tgw_ids = { gateway = "tgw-00000000000000001" }
    nat_gateway_id      = "nat-00000000000000002"
    log_reader_actions  = ["logs:GetLogEvents"]
    project_name        = "mock-network"
    aws_region          = "ap-northeast-2"
    firewall_config = {
      role_type      = "service_linked"
      bucket_name    = "mock-network-firewall-config-test"
      resource_types = ["AWS::NetworkFirewall::Firewall"]
    }
  }

  assert {
    condition = (
      length(aws_iam_role.firewall_config) == 0 &&
      one(aws_iam_service_linked_role.firewall_config).aws_service_name == "config.amazonaws.com" &&
      jsondecode(aws_s3_bucket_policy.firewall_config.policy).Statement[1].Principal.Service == "config.amazonaws.com"
    )
    error_message = "The service-linked configuration must use the Config service principal for S3 delivery."
  }
}

run "reuse_service_linked_role_and_auto_bucket" {
  command = plan

  module {
    source = "./modules/observability"
  }

  variables {
    account_id                       = "111111111111"
    partition                        = "aws"
    analysis_endpoints               = { "instance.spoke_a" = "i-00000000000000004", "endpoint.ssm" = "vpce-00000000000000005" }
    flow_user_ids                    = { "vpc.spoke_a" = "vpc-00000000000000007" }
    observation_tgw_ids              = { gateway = "tgw-00000000000000001" }
    nat_gateway_id                   = "nat-00000000000000002"
    log_reader_actions               = ["logs:GetLogEvents"]
    project_name                     = "mock-network"
    aws_region                       = "ap-northeast-2"
    firewall_config_service_role_arn = "arn:aws:iam::111111111111:role/aws-service-role/config.amazonaws.com/AWSServiceRoleForConfig"
    firewall_config = {
      role_type      = "service_linked"
      bucket_name    = null
      resource_types = ["AWS::NetworkFirewall::Firewall", "AWS::NetworkFirewall::FirewallPolicy", "AWS::NetworkFirewall::RuleGroup", "AWS::NetworkFirewall::TLSInspectionConfiguration"]
    }
  }

  assert {
    condition = (
      length(aws_iam_service_linked_role.firewall_config) == 0 &&
      aws_config_configuration_recorder.firewall.role_arn == var.firewall_config_service_role_arn &&
      aws_s3_bucket.firewall_config.bucket_prefix == "mock-network-config-" &&
      aws_s3_bucket_public_access_block.firewall_config.block_public_acls &&
      aws_s3_bucket_public_access_block.firewall_config.block_public_policy &&
      aws_s3_bucket_public_access_block.firewall_config.ignore_public_acls &&
      aws_s3_bucket_public_access_block.firewall_config.restrict_public_buckets &&
      one(one(aws_s3_bucket_server_side_encryption_configuration.firewall_config.rule).apply_server_side_encryption_by_default).sse_algorithm == "AES256" &&
      jsondecode(aws_s3_bucket_policy.firewall_config.policy).Statement[2].Condition.Bool["aws:SecureTransport"] == "false" &&
      length(one(aws_config_configuration_recorder.firewall.recording_group).resource_types) == 4
    )
    error_message = "Reuse the existing Config service role and record four firewall types to an encrypted private bucket with an automatic name and HTTPS-only access."
  }
}

run "warn_on_static_model_mismatch" {
  command = plan

  module {
    source = "./modules/observability"
  }

  variables {
    account_id          = "111111111111"
    partition           = "aws"
    analysis_endpoints  = { "instance.spoke_a" = "i-00000000000000004", "endpoint.ssm" = "vpce-00000000000000005" }
    flow_user_ids       = { "vpc.spoke_a" = "vpc-00000000000000007" }
    observation_tgw_ids = { gateway = "tgw-00000000000000001" }
    nat_gateway_id      = "nat-00000000000000002"
    log_reader_actions  = ["logs:GetLogEvents"]
    project_name        = "mock-network"
    aws_region          = "ap-northeast-2"
  }

  override_resource {
    target          = aws_ec2_network_insights_analysis.network["ssm"]
    override_during = plan
    values          = { status = "succeeded", path_found = false }
  }

  expect_failures = [check.network_reachability]
}

run "reject_failed_static_analysis" {
  command = plan

  module {
    source = "./modules/observability"
  }

  variables {
    account_id          = "111111111111"
    partition           = "aws"
    analysis_endpoints  = { "instance.spoke_a" = "i-00000000000000004", "endpoint.ssm" = "vpce-00000000000000005" }
    flow_user_ids       = { "vpc.spoke_a" = "vpc-00000000000000007" }
    observation_tgw_ids = { gateway = "tgw-00000000000000001" }
    nat_gateway_id      = "nat-00000000000000002"
    log_reader_actions  = ["logs:GetLogEvents"]
    project_name        = "mock-network"
    aws_region          = "ap-northeast-2"
  }

  override_resource {
    target          = aws_ec2_network_insights_analysis.network["ssm"]
    override_during = plan
    values          = { status = "failed", path_found = false }
  }

  expect_failures = [aws_ec2_network_insights_analysis.network["ssm"]]
}

run "reject_unexpectedly_reachable_path" {
  command = plan

  module {
    source = "./modules/observability"
  }

  variables {
    account_id          = "111111111111"
    partition           = "aws"
    analysis_endpoints  = { "instance.spoke_a" = "i-00000000000000004", "endpoint.ssm" = "vpce-00000000000000005" }
    flow_user_ids       = { "vpc.spoke_a" = "vpc-00000000000000007" }
    observation_tgw_ids = { gateway = "tgw-00000000000000001" }
    nat_gateway_id      = "nat-00000000000000002"
    log_reader_actions  = ["logs:GetLogEvents"]
    project_name        = "mock-network"
    aws_region          = "ap-northeast-2"
    network_analysis_paths = {
      ssm = { source = "instance.spoke_a", destination = "endpoint.ssm", protocol = "tcp", destination_port = 443, expected_reachable = false }
    }
  }

  override_resource {
    target          = aws_ec2_network_insights_analysis.network["ssm"]
    override_during = plan
    values          = { status = "succeeded", path_found = true }
  }

  expect_failures = [aws_ec2_network_insights_analysis.network["ssm"]]
}
