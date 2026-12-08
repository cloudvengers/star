# -----------------------------------------------------------------------------
# 방화벽 정책 및 배치
# -----------------------------------------------------------------------------

# 규칙 평가 순서, 기본 동작 및 TLS 검사 정책
resource "aws_networkfirewall_firewall_policy" "main" {
  name = "inspection-firewall-policy-${var.project_name}"

  tags = {
    Name = "inspection-firewall-policy-${var.project_name}"
  }

  firewall_policy {
    stateless_default_actions          = ["aws:forward_to_sfe"]
    stateless_fragment_default_actions = ["aws:forward_to_sfe"]
    stateful_default_actions           = ["aws:drop_established_app_layer_to_server"]
    tls_inspection_configuration_arn   = aws_networkfirewall_tls_inspection_configuration.main.arn

    stateful_engine_options {
      rule_order              = "STRICT_ORDER"
      stream_exception_policy = "REJECT"
    }

    stateful_rule_group_reference {
      resource_arn = aws_networkfirewall_rule_group.log_only.arn
      priority     = var.firewall_group_priorities.log_only
    }

    stateful_rule_group_reference {
      resource_arn = aws_networkfirewall_rule_group.egress_allow_list.arn
      priority     = var.firewall_group_priorities.business
    }

    dynamic "stateful_rule_group_reference" {
      for_each = var.firewall_managed_groups
      content {
        resource_arn           = "arn:${data.aws_partition.firewall.partition}:network-firewall:${var.aws_region}:aws-managed:stateful-rulegroup/${stateful_rule_group_reference.key}"
        priority               = stateful_rule_group_reference.value.priority
        deep_threat_inspection = stateful_rule_group_reference.key == "AttackInfrastructureStrictOrder" ? var.firewall_atd_deep_threat_inspection : null

        dynamic "override" {
          for_each = stateful_rule_group_reference.value.action == "DROP_TO_ALERT" ? ["DROP_TO_ALERT"] : []
          content {
            action = override.value
          }
        }
      }
    }

    policy_variables {
      rule_variables {
        key = "HOME_NET"
        ip_set {
          definition = var.home_net_cidrs
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition = try(
        length(distinct(local.firewall_priorities)) == length(local.firewall_priorities) &&
        alltrue([for priority in local.firewall_priorities : priority == floor(priority) && priority >= 1 && priority <= 65535]),
        false
      )
      error_message = "Set a distinct integer priority between 1 and 65535 for each custom and managed group."
    }
  }
}

# Transit Gateway에 연결된 네트워크 방화벽
resource "aws_networkfirewall_firewall" "main" {
  name                   = "inspection-firewall-${var.project_name}"
  firewall_policy_arn    = aws_networkfirewall_firewall_policy.main.arn
  transit_gateway_id     = var.transit_gateway_id
  enabled_analysis_types = ["HTTP_HOST", "TLS_SNI"]

  tags = {
    Name = "inspection-firewall-${var.project_name}"
  }

  availability_zone_mapping {
    availability_zone_id = var.availability_zone_id
  }
}
