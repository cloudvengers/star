# 활성 방화벽 정책의 경보 전용 규칙 그룹
resource "aws_networkfirewall_rule_group" "log_only" {
  capacity    = 100
  name        = "basic-log-rules-${var.project_name}"
  type        = "STATEFUL"
  description = "Simple rule group to log specific protocols"

  rule_group {
    rules_source {
      rules_string = file("${path.module}/rules/alerts.rules")
    }

    stateful_rule_options {
      rule_order = "STRICT_ORDER"
    }
  }

  tags = {
    Name = "basic-log-rules-${var.project_name}"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# 현재 정책에 연결하지 않은 송신 허용·차단 규칙 그룹
resource "aws_networkfirewall_rule_group" "egress_allow_list" {
  capacity    = 1000
  name        = "egress-allow-list-${var.project_name}"
  type        = "STATEFUL"
  description = "Example best practice egress allow list rule group"

  rule_group {
    rules_source {
      rules_string = file("${path.module}/rules/egress_allow_list.rules")
    }

    stateful_rule_options {
      rule_order = "STRICT_ORDER"
    }
  }

  tags = {
    Name = "egress-allow-list-${var.project_name}"
  }
}
