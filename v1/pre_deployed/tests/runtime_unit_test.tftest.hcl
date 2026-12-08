mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = { account_id = "111111111111", arn = "arn:aws:iam::111111111111:user/test-deployer" }
  }

  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }

  mock_data "aws_iam_session_context" {
    defaults = { issuer_arn = "arn:aws:iam::111111111111:user/test-deployer" }
  }

  mock_data "aws_ssm_parameter" {
    defaults = { value = "ami-0123456789abcdef0" }
  }

  mock_data "aws_availability_zone" {
    defaults = { zone_id = "usw2-az1" }
  }
}

variables {
  aws_region         = "us-west-2"
  availability_zone  = "us-west-2b"
  instance_type      = "t3.micro"
  log_retention_days = 0
  home_net_cidrs     = ["192.0.2.0/24", "2001:db8::/32"]
}

run "root_contract" {
  command = plan

  override_module {
    target          = module.spoke["spoke_a"]
    override_during = plan
    outputs = {
      instance_id             = "i-00000000000000001"
      workload_route_table_id = "rtb-00000000000000003"
      vpc_id                  = "vpc-00000000000000001"
      security_group_id       = "sg-00000000000000001"
      endpoint_ids            = { ssm = "vpce-00000000000000001", ssmmessages = "vpce-00000000000000002" }
      endpoint_eni_ids        = { ssm = "eni-00000000000000001", ssmmessages = "eni-00000000000000002" }
    }
  }

  override_module {
    target          = module.spoke["spoke_b"]
    override_during = plan
    outputs = {
      instance_id             = "i-00000000000000002"
      workload_route_table_id = "rtb-00000000000000004"
      vpc_id                  = "vpc-00000000000000002"
      security_group_id       = "sg-00000000000000002"
      endpoint_ids            = { ssm = "vpce-00000000000000003", ssmmessages = "vpce-00000000000000004" }
      endpoint_eni_ids        = { ssm = "eni-00000000000000003", ssmmessages = "eni-00000000000000004" }
    }
  }

  override_module {
    target          = module.egress_vpc
    override_during = plan
    outputs = {
      tgw_route_table_id    = "rtb-00000000000000001"
      vpc_id                = "vpc-00000000000000003"
      nat_gateway_id        = "nat-00000000000000001"
      nat_eni_id            = "eni-00000000000000005"
      public_route_table_id = "rtb-00000000000000002"
    }
  }

  override_module {
    target          = module.transit_gateway
    override_during = plan
    outputs = {
      transit_gateway_id   = "tgw-00000000000000001"
      route_table_ids      = { spoke = "tgw-rtb-00000000000000001", egress = "tgw-rtb-00000000000000002", inspection = "tgw-rtb-00000000000000003" }
      attachment_ids       = { spoke_a = "tgw-attach-00000000000000001", spoke_b = "tgw-attach-00000000000000002", egress = "tgw-attach-00000000000000003" }
      attached_gateway_ids = { spoke_a = "tgw-00000000000000001", spoke_b = "tgw-00000000000000001", egress = "tgw-00000000000000001" }
    }
  }

  override_module {
    target          = module.firewall
    override_during = plan
    outputs = {
      firewall_arn               = "arn:aws:network-firewall:us-west-2:111111111111:firewall/mock"
      firewall_tgw_attachment_id = "tgw-attach-00000000000000004"
    }
  }

  override_resource {
    target          = module.observability.aws_sns_topic.network_alarm
    override_during = plan
    values          = { arn = "arn:aws:sns:us-west-2:111111111111:mock-network-alarms" }
  }

  override_resource {
    target          = module.log_centralization.aws_iam_role.network_log_reader
    override_during = plan
    values          = { arn = "arn:aws:iam::111111111111:role/mock-log-reader" }
  }

  override_resource {
    target          = module.log_centralization.aws_kms_key.network_logs[0]
    override_during = plan
    values          = { arn = "arn:aws:kms:us-west-2:111111111111:key/11111111-2222-3333-4444-555555555555" }
  }

  assert {
    condition = (
      data.aws_ssm_parameter.amazon_linux_ami.name == "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64" &&
      output.spoke_a_instance_id == "i-00000000000000001" && output.spoke_b_instance_id == "i-00000000000000002" &&
      output.spoke_a_security_group_id == "sg-00000000000000001" && output.spoke_b_security_group_id == "sg-00000000000000002" &&
      output.egress_tgw_route_table_id == "rtb-00000000000000001" && output.egress_public_route_table_id == "rtb-00000000000000002" &&
      output.transit_gateway_id == "tgw-00000000000000001" && output.tgw_egress_route_table_id == "tgw-rtb-00000000000000002" &&
      output.egress_vpc_attachment_id == "tgw-attach-00000000000000003" && output.firewall_tgw_attachment_id == "tgw-attach-00000000000000004" &&
      output.firewall_arn == "arn:aws:network-firewall:us-west-2:111111111111:firewall/mock"
    )
    error_message = "The root must select the AL2023 AMI and export each existing output from its matching spoke, route table, attachment or firewall."
  }

  assert {
    condition = (
      output.network_alarm_topic_arn == "arn:aws:sns:us-west-2:111111111111:mock-network-alarms" &&
      output.network_log_reader_role_arn == "arn:aws:iam::111111111111:role/mock-log-reader" &&
      output.network_logs_kms_key_arn == "arn:aws:kms:us-west-2:111111111111:key/11111111-2222-3333-4444-555555555555"
    )
    error_message = "The root must export the alarm topic, project log reader and encryption key."
  }

  assert {
    condition = (
      local.analysis_endpoints["endpoint.spoke_a.ssm"] == "vpce-00000000000000001" &&
      local.analysis_endpoints["endpoint.spoke_a.ssmmessages"] == "vpce-00000000000000002" &&
      local.analysis_endpoints["endpoint.spoke_b.ssm"] == "vpce-00000000000000003" &&
      local.analysis_endpoints["endpoint.spoke_b.ssmmessages"] == "vpce-00000000000000004" &&
      output.spoke_ssm_endpoint_eni_ids == {
        spoke_a = { ssm = "eni-00000000000000001", ssmmessages = "eni-00000000000000002" }
        spoke_b = { ssm = "eni-00000000000000003", ssmmessages = "eni-00000000000000004" }
      }
    )
    error_message = "Each service must resolve to its own spoke endpoint for path analysis and its own ENI for flow-log filtering."
  }
}

run "default_observation_scope" {
  command = plan

  variables {
    log_retention_days = null
  }

  assert {
    condition = (
      toset(keys(local.network_flow_logs.user)) == toset(["vpc.spoke_a", "vpc.spoke_b", "vpc.egress"]) &&
      alltrue([for target in local.network_flow_logs.user : target.traffic_type == "ALL"]) &&
      local.network_flow_logs.zonal_nat.traffic_type == "ALL" && toset(keys(local.network_flow_logs.tgw)) == toset(["gateway"]) &&
      length(local.network_flow_logs.groups) == 5 && alltrue([for days in local.network_flow_logs.groups : days == 30]) &&
      toset(output.network_log_group_names) == setunion(
        [for name in ["spoke-a", "spoke-b", "egress", "tgw", "nat"] : "/${var.project_name}/network/flow/${name}"],
        ["/${var.project_name}/egress-fw/flow", "/${var.project_name}/egress-fw/alert"]
      ) && var.log_retention_days == 30 && var.network_log_centralization.encryption == "CUSTOMER_MANAGED"
    )
    error_message = "The default plan must cover both spokes, egress, TGW and zonal NAT with five 30-day flow-log groups plus FLOW and ALERT."
  }

  assert {
    condition = (
      length(var.network_analysis_paths) == 6 &&
      alltrue(flatten([for spoke in ["spoke_a", "spoke_b"] : [for service in ["ssm", "ssmmessages"] :
        var.network_analysis_paths["${spoke}_${service}"].source == "instance.${spoke}" &&
        var.network_analysis_paths["${spoke}_${service}"].destination == "endpoint.${spoke}.${service}" &&
        var.network_analysis_paths["${spoke}_${service}"].expected_reachable
      ]])) &&
      alltrue([for src, dst in { spoke_a = "spoke_b", spoke_b = "spoke_a" } :
        var.network_analysis_paths["${src}_to_${dst}"].source == "instance.${src}" &&
        var.network_analysis_paths["${src}_to_${dst}"].destination == "instance.${dst}" &&
        !var.network_analysis_paths["${src}_to_${dst}"].expected_reachable
      ]) && alltrue([for path in var.network_analysis_paths : path.protocol == "tcp" && path.destination_port == 443])
    )
    error_message = "Both local services must expect TCP 443 reachability in each spoke. Both directions between instances must expect TCP 443 to be blocked."
  }

  assert {
    condition = (
      length(var.network_alarm_policy.email_subscriptions) == 0 &&
      var.network_alarm_policy.alarms.drop_percent.threshold == 0.01 &&
      alltrue([for key, policy in var.network_alarm_policy.alarms :
        (key == "drop_percent" || policy.threshold == 0) && policy.period == 60 && policy.comparison == "GreaterThanThreshold" &&
        policy.evaluation_periods == 3 && policy.datapoints_to_alarm == 2 && policy.missing == "notBreaching"
      ])
    )
    error_message = "Default alarms must use two of three one-minute periods, thresholds of zero counts and 0.01 percent, and no email recipients."
  }
}

run "reject_region" {
  command = plan

  variables {
    aws_region = "invalid"
  }

  expect_failures = [var.aws_region]
}

run "reject_mismatched_zone" {
  command = plan

  variables {
    availability_zone = "us-east-1a"
  }

  expect_failures = [var.availability_zone]
}

run "reject_project_name" {
  command = plan

  variables {
    project_name = "name_with_underscore"
  }

  expect_failures = [var.project_name]
}

run "reject_spoke_prefix" {
  command = plan

  variables {
    spoke_a_vpc_cidr = "10.1.0.0/17"
  }

  expect_failures = [var.spoke_a_vpc_cidr]
}

run "reject_host_bits" {
  command = plan

  variables {
    spoke_b_vpc_cidr = "10.2.0.1/16"
  }

  expect_failures = [var.spoke_b_vpc_cidr]
}

run "reject_reserved_vpc" {
  command = plan

  variables {
    egress_vpc_cidr = "169.254.0.0/16"
  }

  expect_failures = [var.egress_vpc_cidr]
}

run "reject_overlap" {
  command = plan

  variables {
    spoke_b_vpc_cidr = "10.1.0.0/16"
  }

  expect_failures = [var.egress_vpc_cidr]
}

run "reject_retention" {
  command = plan

  variables {
    log_retention_days = 2
  }

  expect_failures = [var.log_retention_days]
}

run "reject_empty_home_net" {
  command = plan

  variables {
    home_net_cidrs = []
  }

  expect_failures = [var.home_net_cidrs]
}

run "reject_malformed_home_net" {
  command = plan

  variables {
    home_net_cidrs = ["192.0.2.0/33"]
  }

  expect_failures = [var.home_net_cidrs]
}
