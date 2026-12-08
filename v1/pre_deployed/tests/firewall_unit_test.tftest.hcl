mock_provider "aws" {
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

override_resource {
  target          = aws_networkfirewall_rule_group.log_only
  override_during = plan
  values          = { arn = "arn:aws:network-firewall:us-east-1:123456789012:stateful-rulegroup/basic-log-rules-firewall-test" }
}

variables {
  transit_gateway_id   = "tgw-00000000000000001"
  availability_zone_id = "use1-az1"
  log_retention_days   = 14
  logs_kms_key_arn     = "arn:aws:kms:us-east-1:123456789012:key/11111111-2222-3333-4444-555555555555"
  project_name         = "firewall-test"
  home_net_cidrs       = ["10.1.0.0/16", "10.2.0.0/16"]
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
      one(aws_networkfirewall_firewall_policy.main.firewall_policy[0].stateful_rule_group_reference).resource_arn == aws_networkfirewall_rule_group.log_only.arn &&
      one(aws_networkfirewall_firewall_policy.main.firewall_policy[0].stateful_engine_options).rule_order == "STRICT_ORDER" &&
      one(aws_networkfirewall_firewall_policy.main.firewall_policy[0].policy_variables[0].rule_variables).key == "HOME_NET" &&
      toset(one(aws_networkfirewall_firewall_policy.main.firewall_policy[0].policy_variables[0].rule_variables).ip_set[0].definition) == toset(var.home_net_cidrs)
    )
    error_message = "The strict-order policy must reference only the alert group and receive the configured HOME_NET CIDRs."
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
    condition = (
      aws_networkfirewall_logging_configuration.main.enable_monitoring_dashboard &&
      aws_networkfirewall_firewall.main.enabled_analysis_types == toset(["HTTP_HOST", "TLS_SNI"]) &&
      alltrue([for group in [aws_cloudwatch_log_group.firewall_flow, aws_cloudwatch_log_group.firewall_alert] :
        group.kms_key_id == var.logs_kms_key_arn && group.retention_in_days == 14
      ]) &&
      aws_networkfirewall_logging_configuration.main.firewall_arn == aws_networkfirewall_firewall.main.arn &&
      { for destination in aws_networkfirewall_logging_configuration.main.logging_configuration[0].log_destination_config :
        destination.log_type => destination.log_destination["logGroup"] if destination.log_destination_type == "CloudWatchLogs"
      } == { FLOW = "/firewall-test/egress-fw/flow", ALERT = "/firewall-test/egress-fw/alert" }
    )
    error_message = "The dashboard and host analysis must be enabled. FLOW and ALERT must use their encrypted groups with 14-day retention."
  }
}
