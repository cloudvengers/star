variable "firewall_tls_inspection" {}

mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }

  mock_resource "aws_networkfirewall_tls_inspection_configuration" {
    override_during = plan
    defaults        = { arn = "arn:aws:network-firewall:us-east-1:123456789012:tls-configuration/firewall-test" }
  }

  mock_resource "aws_ec2_managed_prefix_list" {
    override_during = plan
    defaults        = { arn = "arn:aws:ec2:us-east-1:123456789012:prefix-list/pl-00000000000000001" }
  }

  mock_resource "aws_networkfirewall_firewall" {
    override_during = plan
    defaults = {
      arn = "arn:aws:network-firewall:us-east-1:123456789012:firewall/inspection-firewall-firewall-test"
      firewall_status = [{
        transit_gateway_attachment_sync_states = [{ attachment_id = "tgw-attach-00000000000000001" }]
      }]
    }
  }

  mock_resource "aws_networkfirewall_firewall_policy" {
    override_during = plan
    defaults        = { arn = "arn:aws:network-firewall:us-east-1:123456789012:firewall-policy/inspection-firewall-policy-firewall-test" }
  }
}

variables {
  aws_region           = "us-east-1"
  project_name         = "firewall-test"
  home_net_cidrs       = ["10.1.0.0/16", "10.2.0.0/16"]
  spoke_cidrs          = ["10.1.0.0/16", "10.2.0.0/16"]
  availability_zone_id = "use1-az1"
  transit_gateway_id   = "tgw-00000000000000001"
  endpoint_eni_ids = {
    ssm = "eni-00000000000000001", ssmmessages = "eni-00000000000000002", ec2messages = "eni-00000000000000003"
  }
  log_retention_days = 30
}

override_resource {
  target          = aws_networkfirewall_rule_group.log_only
  override_during = plan
  values          = { arn = "arn:aws:network-firewall:us-east-1:123456789012:stateful-rulegroup/basic-log-rules-firewall-test" }
}

override_resource {
  target          = aws_networkfirewall_rule_group.egress_allow_list
  override_during = plan
  values          = { arn = "arn:aws:network-firewall:us-east-1:123456789012:stateful-rulegroup/egress-allow-list-firewall-test" }
}

override_data {
  target          = data.aws_network_interface.firewall_ssm["ssm"]
  override_during = plan
  values          = { private_ip = "10.240.1.10" }
}

override_data {
  target          = data.aws_network_interface.firewall_ssm["ssmmessages"]
  override_during = plan
  values          = { private_ip = "10.240.1.11" }
}

override_data {
  target          = data.aws_network_interface.firewall_ssm["ec2messages"]
  override_during = plan
  values          = { private_ip = "10.240.1.12" }
}

run "firewall_plan" {
  command = plan

  module {
    source = "./modules/firewall"
  }

  assert {
    condition = (
      aws_networkfirewall_firewall.main.transit_gateway_id == "tgw-00000000000000001" &&
      one(aws_networkfirewall_firewall.main.availability_zone_mapping).availability_zone_id == "use1-az1" &&
      aws_networkfirewall_firewall.main.firewall_policy_arn == aws_networkfirewall_firewall_policy.main.arn &&
      output.firewall_tgw_attachment_id == "tgw-attach-00000000000000001"
    )
    error_message = "The firewall must use the selected TGW, AZ ID and policy, and export the attachment ID from its status."
  }

  assert {
    condition = (
      aws_networkfirewall_firewall_policy.main.firewall_policy[0].stateful_default_actions == toset(["aws:drop_established_app_layer_to_server"]) &&
      one(aws_networkfirewall_firewall_policy.main.firewall_policy[0].stateful_engine_options).rule_order == "STRICT_ORDER" &&
      one(aws_networkfirewall_firewall_policy.main.firewall_policy[0].policy_variables[0].rule_variables).key == "HOME_NET" &&
      toset(one(aws_networkfirewall_firewall_policy.main.firewall_policy[0].policy_variables[0].rule_variables).ip_set[0].definition) == toset(var.home_net_cidrs)
    )
    error_message = "The strict-order policy must use server-directed application drop and the supplied HOME_NET CIDRs."
  }

  assert {
    condition = { for ref in aws_networkfirewall_firewall_policy.main.firewall_policy[0].stateful_rule_group_reference :
      ref.resource_arn => { priority = ref.priority, action = try(one(ref.override).action, "DEFAULT") }
      } == merge({
        (aws_networkfirewall_rule_group.log_only.arn)          = { priority = var.firewall_group_priorities.log_only, action = "DEFAULT" }
        (aws_networkfirewall_rule_group.egress_allow_list.arn) = { priority = var.firewall_group_priorities.business, action = "DEFAULT" }
        }, { for name, group in var.firewall_managed_groups :
        "arn:aws:network-firewall:${var.aws_region}:aws-managed:stateful-rulegroup/${name}" => { priority = group.priority, action = group.action }
    })
    error_message = "Each custom and managed group must have its configured priority and drop action."
  }

  assert {
    condition = one([for ref in aws_networkfirewall_firewall_policy.main.firewall_policy[0].stateful_rule_group_reference :
      tobool(ref.deep_threat_inspection) if endswith(ref.resource_arn, "/AttackInfrastructureStrictOrder")
    ]) == var.firewall_atd_deep_threat_inspection
    error_message = "The ATD group must use the explicitly selected service log analysis setting."
  }

  assert {
    condition = (
      aws_networkfirewall_rule_group.log_only.name == "basic-log-rules-firewall-test" &&
      aws_networkfirewall_rule_group.egress_allow_list.name == "egress-allow-list-firewall-test"
    )
    error_message = "Both rule group names must include the project name."
  }

  assert {
    condition = alltrue([
      for suffix in [".ru", ".xyz", ".info", ".onion"] :
      strcontains(aws_networkfirewall_rule_group.log_only.rule_group[0].rules_source[0].rules_string, "tls.sni; content:\"${suffix}\"; nocase; endswith;") &&
      strcontains(aws_networkfirewall_rule_group.log_only.rule_group[0].rules_source[0].rules_string, "http.host; content:\"${suffix}\"; endswith;")
    ])
    error_message = "The alert group must match each configured TLD at the end of both the TLS SNI and HTTP host."
  }

  assert {
    condition     = aws_networkfirewall_firewall.main.enabled_analysis_types == toset(["HTTP_HOST", "TLS_SNI"])
    error_message = "Traffic analysis must collect HTTP Host and TLS SNI."
  }

  assert {
    condition = (
      split("\n", aws_networkfirewall_rule_group.egress_allow_list.rule_group[0].rules_source[0].rules_string) == tolist([
        "pass tcp [${var.spoke_cidrs[0]},${var.spoke_cidrs[1]}] any -> [10.240.1.12,10.240.1.10,10.240.1.11] 443 (flow:to_server; sid:2000000;)",
        "pass tls @Clients any -> 198.51.100.0/24 443 (flow:to_server; tls.sni; content:\"app.example.test\"; startswith; endswith; nocase; sid:2000001;)"
      ]) &&
      one(aws_networkfirewall_rule_group.egress_allow_list.rule_group[0].reference_sets[0].ip_set_references).key == "Clients" &&
      one(aws_networkfirewall_rule_group.egress_allow_list.rule_group[0].reference_sets[0].ip_set_references).ip_set_reference[0].reference_arn == aws_ec2_managed_prefix_list.firewall["Clients"].arn &&
      toset([for entry in aws_ec2_managed_prefix_list.firewall["Clients"].entry : entry.cidr]) == var.firewall_prefix_lists["Clients"].cidrs &&
      aws_ec2_managed_prefix_list.firewall["Clients"].max_entries == var.firewall_prefix_lists["Clients"].max_entries
    )
    error_message = "Allow only the three endpoint IPs on TCP 443 and the explicit business rule, with its supplied prefix list."
  }

  assert {
    condition = (
      aws_networkfirewall_firewall_policy.main.firewall_policy[0].tls_inspection_configuration_arn == aws_networkfirewall_tls_inspection_configuration.main.arn &&
      aws_networkfirewall_tls_inspection_configuration.main.tls_inspection_configuration[0].server_certificate_configuration[0].certificate_authority_arn == var.firewall_tls_inspection.certificate_authority_arn &&
      length(aws_networkfirewall_tls_inspection_configuration.main.tls_inspection_configuration[0].server_certificate_configuration[0].server_certificate) == 0 &&
      aws_networkfirewall_tls_inspection_configuration.main.tls_inspection_configuration[0].server_certificate_configuration[0].check_certificate_revocation_status[0].revoked_status_action == var.firewall_tls_inspection.revocation.revoked &&
      aws_networkfirewall_tls_inspection_configuration.main.tls_inspection_configuration[0].server_certificate_configuration[0].check_certificate_revocation_status[0].unknown_status_action == var.firewall_tls_inspection.revocation.unknown &&
      alltrue([for index, scope in aws_networkfirewall_tls_inspection_configuration.main.tls_inspection_configuration[0].server_certificate_configuration[0].scope :
        toset(scope.protocols) == toset([6]) &&
        toset(scope.source[*].address_definition) == var.firewall_tls_inspection.scopes[index].sources &&
        toset(scope.destination[*].address_definition) == var.firewall_tls_inspection.scopes[index].destinations &&
        toset([for p in scope.source_ports : { from = p.from_port, to = p.to_port }]) == var.firewall_tls_inspection.scopes[index].source_ports &&
        toset([for p in scope.destination_ports : { from = p.from_port, to = p.to_port }]) == var.firewall_tls_inspection.scopes[index].destination_ports
      ]) &&
      length(aws_networkfirewall_tls_inspection_configuration.main.tls_inspection_configuration[0].server_certificate_configuration[0].scope) == length(var.firewall_tls_inspection.scopes)
    )
    error_message = "TLS inspection must use the configured certificate, revocation actions and TCP scopes."
  }

  assert {
    condition = (
      aws_networkfirewall_logging_configuration.main.firewall_arn == aws_networkfirewall_firewall.main.arn &&
      { for destination in aws_networkfirewall_logging_configuration.main.logging_configuration[0].log_destination_config :
        destination.log_type => destination.log_destination["logGroup"] if destination.log_destination_type == "CloudWatchLogs"
      } == { FLOW = "/firewall-test/egress-fw/flow", ALERT = "/firewall-test/egress-fw/alert", TLS = "/firewall-test/egress-fw/tls" }
    )
    error_message = "FLOW, ALERT and TLS must use their respective CloudWatch log groups on this firewall."
  }

  assert {
    condition     = aws_networkfirewall_logging_configuration.main.enable_monitoring_dashboard
    error_message = "The detailed firewall monitoring dashboard must be enabled."
  }

  assert {
    condition = (
      aws_cloudwatch_log_group.firewall["flow"].retention_in_days == 30 &&
      aws_cloudwatch_log_group.firewall["alert"].retention_in_days == 30 &&
      aws_cloudwatch_log_group.firewall["tls"].retention_in_days == var.firewall_tls_log_retention_days
    )
    error_message = "FLOW and ALERT must retain 30 days by default, and TLS must use its explicit retention."
  }
}

run "inbound_tls_and_ssm_only" {
  command = plan

  module {
    source = "./modules/firewall"
  }

  variables {
    firewall_business_rules = []
    firewall_alert_source   = "@Clients"
    firewall_tls_inspection = merge(var.firewall_tls_inspection, {
      direction                 = "INBOUND"
      certificate_authority_arn = null
      server_certificate_arns   = [var.firewall_tls_inspection.certificate_authority_arn]
      revocation                = null
    })
  }

  assert {
    condition = (
      one(aws_networkfirewall_tls_inspection_configuration.main.tls_inspection_configuration[0].server_certificate_configuration[0].server_certificate).resource_arn == one(var.firewall_tls_inspection.server_certificate_arns) &&
      length(aws_networkfirewall_tls_inspection_configuration.main.tls_inspection_configuration[0].server_certificate_configuration[0].check_certificate_revocation_status) == 0 &&
      length(split("\n", aws_networkfirewall_rule_group.egress_allow_list.rule_group[0].rules_source[0].rules_string)) == 1 &&
      length(aws_networkfirewall_rule_group.egress_allow_list.rule_group[0].reference_sets) == 0 &&
      one(aws_networkfirewall_rule_group.log_only.rule_group[0].reference_sets[0].ip_set_references).ip_set_reference[0].reference_arn == aws_ec2_managed_prefix_list.firewall["Clients"].arn &&
      strcontains(aws_networkfirewall_rule_group.log_only.rule_group[0].rules_source[0].rules_string, "alert ip @Clients ")
    )
    error_message = "Inbound-only TLS must use the server certificate, and an empty business list must leave only central SSM while alerts use their selected prefix list."
  }
}

run "reject_duplicate_group_priorities" {
  command = plan

  module {
    source = "./modules/firewall"
  }

  variables {
    firewall_group_priorities = { log_only = 10, business = 10 }
  }

  expect_failures = [aws_networkfirewall_firewall_policy.main]
}

run "reject_reversed_firewall_port_range" {
  command = plan

  module {
    source = "./modules/firewall"
  }

  variables {
    firewall_business_rules = [{
      protocol         = "tcp"
      source           = "@Clients"
      source_port      = "any"
      direction        = "->"
      destination      = "any"
      destination_port = "443:80"
    }]
  }

  expect_failures = [aws_networkfirewall_rule_group.egress_allow_list]
}

run "business_rule_domain_matching" {
  command = plan

  module {
    source = "./modules/firewall"
  }

  variables {
    firewall_business_rules = [
      { protocol = "http", source = "@Clients", source_port = "any", direction = "->", destination = "198.51.100.0/24", destination_port = "80", domain = "ApP.Example.TeSt" },
      { protocol = "tcp", source = "@Clients", source_port = "any", direction = "->", destination = "any", destination_port = "8000:8080" },
      { protocol = "tls", source = "@Clients", source_port = "any", direction = "->", destination = "any", destination_port = "443", domain = "ApP.Example.TeSt" }
    ]
  }

  assert {
    condition = slice(split("\n", aws_networkfirewall_rule_group.egress_allow_list.rule_group[0].rules_source[0].rules_string), 1, 4) == tolist([
      "pass http @Clients any -> 198.51.100.0/24 80 (flow:to_server; http.host; content:\"app.example.test\"; startswith; endswith; sid:2000001;)",
      "pass tcp @Clients any -> any 8000:8080 (sid:2000002;)",
      "pass tls @Clients any -> any 443 (flow:to_server; tls.sni; content:\"ApP.Example.TeSt\"; startswith; endswith; nocase; sid:2000003;)"
    ])
    error_message = "Unexpected HTTP Host, plain TCP or TLS SNI rule text or SID order."
  }
}
