mock_provider "tls" {
  mock_resource "tls_self_signed_cert" {
    override_during = plan
    defaults        = { cert_pem = "-----BEGIN CERTIFICATE-----\nTEST-CA\n-----END CERTIFICATE-----\n" }
  }
}

mock_provider "aws" {
  mock_resource "aws_ec2_network_insights_analysis" {
    override_during = plan
    defaults        = { status = "succeeded", path_found = true }
  }

  mock_data "aws_iam_roles" {
    defaults = { arns = [], names = [] }
  }

  mock_data "aws_iam_session_context" {
    defaults = { issuer_arn = "arn:aws:iam::111111111111:user/test-deployer" }
  }

  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }

  mock_data "aws_caller_identity" {
    defaults = { account_id = "111111111111", arn = "arn:aws:iam::111111111111:user/test-deployer" }
  }

  mock_data "aws_ssm_parameter" {
    defaults = { value = "ami-0123456789abcdef0" }
  }

  mock_data "aws_availability_zone" {
    defaults = { zone_id = "usw2-az1" }
  }

  mock_resource "aws_kms_key" {
    override_during = plan
    defaults        = { arn = "arn:aws:kms:us-west-2:111111111111:key/11111111-2222-3333-4444-555555555555" }
  }

  mock_resource "aws_acm_certificate" {
    override_during = plan
    defaults = {
      arn = "arn:aws:acm:us-west-2:111111111111:certificate/11111111-2222-3333-4444-555555555555"
    }
  }
}

override_resource {
  target          = module.spoke["spoke_a"].aws_instance.main
  override_during = plan
  values          = { id = "i-00000000000000001" }
}

override_resource {
  target          = module.spoke["spoke_b"].aws_instance.main
  override_during = plan
  values          = { id = "i-00000000000000002" }
}

override_resource {
  target          = module.observability.aws_ec2_network_insights_analysis.network["spoke_a_to_spoke_b"]
  override_during = plan
  values          = { status = "succeeded", path_found = false }
}

override_resource {
  target          = module.observability.aws_ec2_network_insights_analysis.network["spoke_b_to_spoke_a"]
  override_during = plan
  values          = { status = "succeeded", path_found = false }
}

variables {
  aws_region         = "us-west-2"
  availability_zone  = "us-west-2b"
  instance_type      = "t3.micro"
  log_retention_days = 0
  home_net_cidrs     = ["192.0.2.0/24", "2001:db8::/32"]
}

run "spoke_runtime" {
  command = plan

  override_resource {
    target          = module.egress_vpc.aws_nat_gateway.main
    override_during = plan
    values          = { route_table_id = "rtb-00000000000000001" }
  }

  assert {
    condition     = output.egress_nat_route_table_id == "rtb-00000000000000001"
    error_message = "The egress NAT route table output must identify the Regional NAT Gateway's route table."
  }

  assert {
    condition = (
      data.aws_ssm_parameter.amazon_linux_ami.name == "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64" &&
      output.spoke_a_instance_id == "i-00000000000000001" && output.spoke_b_instance_id == "i-00000000000000002"
    )
    error_message = "The deployment must select the regional AL2023 AMI and export the instance ID of each spoke."
  }
}

run "outbound_tls_defaults" {
  command = plan

  variables {
    spoke_a_vpc_cidr                    = "172.20.0.0/16"
    firewall_alert_source               = null
    firewall_atd_deep_threat_inspection = null
    firewall_business_rules             = null
    firewall_group_priorities           = null
    firewall_managed_groups             = null
    firewall_prefix_lists               = null
    firewall_tls_log_retention_days     = null
    firewall_tls_inspection             = null
  }

  assert {
    condition = (
      var.firewall_tls_inspection.direction == "OUTBOUND" &&
      length(var.firewall_tls_inspection.server_certificate_arns) == 0 &&
      var.firewall_tls_inspection.revocation.revoked == "REJECT" &&
      var.firewall_tls_inspection.revocation.unknown == "DROP" &&
      local.tls_scopes[0].sources == toset([var.spoke_a_vpc_cidr, var.spoke_b_vpc_cidr]) &&
      local.firewall_prefix_lists.SpokeSources.cidrs == local.tls_scopes[0].sources &&
      var.firewall_tls_inspection.scopes[0].destinations == toset(["0.0.0.0/0"]) &&
      var.firewall_tls_inspection.scopes[0].destination_ports == toset([{ from = 443, to = 443 }])
    )
    error_message = "Outbound TLS must default to both spokes, all IPv4 destinations, certificate checks and HTTPS-only inspection without CA ARN input."
  }

  assert {
    condition = (
      output.firewall_ca_certificate_pem == "-----BEGIN CERTIFICATE-----\nTEST-CA\n-----END CERTIFICATE-----\n" &&
      output.firewall_ca_certificate_arn == "arn:aws:acm:us-west-2:111111111111:certificate/11111111-2222-3333-4444-555555555555"
    )
    error_message = "The deployment must export the inspection CA's public certificate and ACM ARN."
  }
}

run "firewall_ca_certificate" {
  command = plan

  module {
    source = "./modules/firewall_ca"
  }

  variables {
    project_name = "test"
  }

  assert {
    condition = (
      tls_self_signed_cert.main.is_ca_certificate &&
      toset(tls_self_signed_cert.main.allowed_uses) == toset(["digital_signature", "cert_signing", "crl_signing"]) &&
      tls_self_signed_cert.main.private_key_pem == null &&
      aws_acm_certificate.main.private_key == null &&
      aws_secretsmanager_secret_version.main.secret_string == null &&
      aws_acm_certificate.main.certificate_body == output.certificate_pem &&
      output.certificate_arn == aws_acm_certificate.main.arn
    )
    error_message = "Terraform must create the CA, import its public certificate into ACM and use write-only private key fields."
  }
}

run "network_observability_defaults" {
  command = plan

  variables {
    firewall_config            = null
    network_alarm_policy       = {}
    network_analysis_paths     = null
    network_flow_logs          = null
    network_log_centralization = null
  }

  assert {
    condition = (
      output.deployment_account_id == "111111111111" &&
      var.firewall_config.role_type == "service_linked" &&
      var.firewall_config.bucket_name == null &&
      length(var.firewall_config.resource_types) == 4 &&
      length(local.network_flow_logs.groups) == 6 &&
      keys(local.network_flow_logs.tgw) == ["gateway"] &&
      length(local.network_flow_logs.user) == 4 &&
      alltrue([for target in values(local.network_flow_logs.user) : target.traffic_type == "ALL"]) &&
      alltrue([for name, days in local.network_flow_logs.groups : startswith(name, "/${var.project_name}/network/flow/") && days == 30]) &&
      local.network_alarm_policy.nat_zones == toset([var.availability_zone]) &&
      var.network_alarm_policy.alarms.no_route.threshold == 0 &&
      var.network_alarm_policy.alarms.drop_percent.threshold == 0.01 &&
      alltrue([for policy in values(var.network_alarm_policy.alarms) : policy.period == 60 && policy.evaluation_periods == 3 && policy.datapoints_to_alarm == 2 && policy.missing == "notBreaching"]) &&
      var.network_log_centralization.encryption == "CUSTOMER_MANAGED" &&
      length(output.network_log_group_names) == 9 &&
      length(var.network_analysis_paths) == 8 &&
      length([for path in values(var.network_analysis_paths) : path if path.expected_reachable]) == 6 &&
      length([for path in values(var.network_analysis_paths) : path if !path.expected_reachable]) == 2
    )
    error_message = "Unexpected defaults for flow logs, alarms, AWS Config, log encryption or the eight reachability paths."
  }
}

run "flow_log_group_name_boundary" {
  command = plan

  variables {
    project_name = "p"
    network_flow_logs = {
      groups            = { (format("%0496d", 0)) = 30, "/test/flows" = 7 }
      reader_role_names = []
      tgw               = { gateway = format("%0496d", 0) }
      regional_nat      = { log_group = "/test/flows", traffic_type = "ALL" }
      user              = { "vpc.spoke_a" = { log_group = "/test/flows", traffic_type = "ALL" } }
    }
  }

  assert {
    condition = tolist(output.network_log_group_names) == tolist([
      "/test/flows", format("/p/network/flow/%0496d", 0),
      "/p/egress-fw/flow", "/p/egress-fw/alert", "/p/egress-fw/tls"
    ])
    error_message = "Keep the absolute name, the 512-character prefixed name and the firewall log group names in order."
  }
}

run "reject_overlong_flow_log_group_name" {
  command = plan

  variables {
    project_name = "p"
    network_flow_logs = {
      groups            = { (format("%0497d", 0)) = 30 }
      reader_role_names = []
      tgw               = { gateway = format("%0497d", 0) }
      regional_nat      = { log_group = format("%0497d", 0), traffic_type = "ALL" }
      user              = { "vpc.spoke_a" = { log_group = format("%0497d", 0), traffic_type = "ALL" } }
    }
  }

  expect_failures = [var.network_flow_logs]
}

run "reject_firewall_log_group_name_collision" {
  command = plan

  variables {
    project_name = "p"
    network_flow_logs = {
      groups            = { "/p/egress-fw/flow" = 30 }
      reader_role_names = []
      tgw               = { gateway = "/p/egress-fw/flow" }
      regional_nat      = { log_group = "/p/egress-fw/flow", traffic_type = "ALL" }
      user              = { "vpc.spoke_a" = { log_group = "/p/egress-fw/flow", traffic_type = "ALL" } }
    }
  }

  expect_failures = [var.network_flow_logs]
}

run "reject_invalid_alarm_email" {
  command = plan

  variables {
    network_alarm_policy = { email_subscriptions = ["invalid"] }
  }

  expect_failures = [var.network_alarm_policy]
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

run "accept_firewall_port_range_limits" {
  command = plan

  variables {
    firewall_prefix_lists = null
    firewall_alert_source = null
    firewall_business_rules = [{
      protocol         = "tcp"
      source           = "any"
      source_port      = "0:65535"
      direction        = "->"
      destination      = "any"
      destination_port = "65535"
    }]
  }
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
