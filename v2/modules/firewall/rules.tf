# -----------------------------------------------------------------------------
# 주소 목록 및 트래픽 규칙
# -----------------------------------------------------------------------------

# 방화벽 규칙에서 이름으로 참조할 CIDR 목록
resource "aws_ec2_managed_prefix_list" "firewall" {
  for_each = var.firewall_prefix_lists

  name           = "${var.project_name}-${each.key}"
  address_family = each.value.address_family
  max_entries    = each.value.max_entries

  dynamic "entry" {
    for_each = each.value.cidrs
    content {
      cidr = entry.value
    }
  }
}

# 국가·도메인 접미사·프로토콜별 경보 규칙
resource "aws_networkfirewall_rule_group" "log_only" {
  capacity    = 100
  name        = "basic-log-rules-${var.project_name}"
  type        = "STATEFUL"
  description = "Alerts for selected countries, domain suffixes and protocols"

  tags = {
    Name = "basic-log-rules-${var.project_name}"
  }

  rule_group {
    dynamic "reference_sets" {
      for_each = local.alert_prefix_names
      content {
        ip_set_references {
          key = reference_sets.key
          ip_set_reference {
            reference_arn = aws_ec2_managed_prefix_list.firewall[reference_sets.key].arn
          }
        }
      }
    }

    rules_source {
      rules_string = templatefile(
        coalesce(var.firewall_alert_rules_file, "${path.module}/rules/alerts.rules.tftpl"),
        { alert_source = var.firewall_alert_source }
      )
    }

    stateful_rule_options {
      rule_order = "STRICT_ORDER"
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

locals {
  business_ports = flatten([for rule in var.firewall_business_rules : [
    for port in [rule.source_port, rule.destination_port] : {
      protocol = rule.protocol
      text     = port
      bounds   = try([for number in split(":", port) : tonumber(number)], [])
    } if port != "any"
  ]])
}

# SSM 연결과 지정된 업무 트래픽의 허용 규칙
resource "aws_networkfirewall_rule_group" "egress_allow_list" {
  capacity    = 1000
  name        = "egress-allow-list-${var.project_name}"
  type        = "STATEFUL"
  description = "Central SSM and approved business flows"

  tags = {
    Name = "egress-allow-list-${var.project_name}"
  }

  rule_group {
    dynamic "reference_sets" {
      for_each = length(local.business_prefix_names) > 0 ? [local.business_prefix_names] : []
      content {
        dynamic "ip_set_references" {
          for_each = reference_sets.value
          content {
            key = ip_set_references.key
            ip_set_reference {
              reference_arn = aws_ec2_managed_prefix_list.firewall[ip_set_references.key].arn
            }
          }
        }
      }
    }

    rules_source {
      rules_string = join("\n", concat(
        ["pass tcp [${local.spoke_addresses}] any -> [${local.ssm_addresses}] 443 (flow:to_server; sid:2000000;)"],
        local.business_rules
      ))
    }

    stateful_rule_options {
      rule_order = "STRICT_ORDER"
    }
  }

  lifecycle {
    precondition {
      condition = alltrue([for port in local.business_ports :
        contains(["tcp", "udp", "http", "tls"], port.protocol) && can(regex("^[0-9]{1,5}(:[0-9]{1,5})?$", port.text))
      ])
      error_message = "Use any, a port number or a start:end range. IP and ICMP rules require any."
    }

    precondition {
      condition     = alltrue([for number in flatten(local.business_ports[*].bounds) : number <= 65535])
      error_message = "Port numbers must not exceed 65535."
    }

    precondition {
      condition     = alltrue([for port in local.business_ports : port.bounds[0] <= port.bounds[1] if length(port.bounds) == 2])
      error_message = "The start of a port range must not exceed its end."
    }

    precondition {
      condition = (
        length(local.business_prefix_names) <= 5 &&
        length(setsubtract(toset(keys(var.firewall_prefix_lists)), setunion(local.business_prefix_names, local.alert_prefix_names))) == 0
      )
      error_message = "Use at most five IP set references in the business group and use each configured list in an alert or business rule."
    }
  }
}
