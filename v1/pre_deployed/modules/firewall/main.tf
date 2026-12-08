# 경보 규칙 평가 순서와 스트림 예외 처리 정책
resource "aws_networkfirewall_firewall_policy" "main" {
  name = "inspection-firewall-policy-${var.project_name}"

  firewall_policy {
    stateless_default_actions          = ["aws:forward_to_sfe"]
    stateless_fragment_default_actions = ["aws:forward_to_sfe"]

    stateful_engine_options {
      rule_order              = "STRICT_ORDER"
      stream_exception_policy = "REJECT"
    }

    stateful_rule_group_reference {
      resource_arn = aws_networkfirewall_rule_group.log_only.arn
      priority     = 100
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

  tags = {
    Name = "inspection-firewall-policy-${var.project_name}"
  }
}

# Transit Gateway에 직접 연결된 네트워크 방화벽
resource "aws_networkfirewall_firewall" "main" {
  name                   = "inspection-firewall-${var.project_name}"
  firewall_policy_arn    = aws_networkfirewall_firewall_policy.main.arn
  transit_gateway_id     = var.transit_gateway_id
  enabled_analysis_types = ["HTTP_HOST", "TLS_SNI"]

  availability_zone_mapping {
    availability_zone_id = var.availability_zone_id
  }

  tags = {
    Name = "inspection-firewall-${var.project_name}"
  }
}
