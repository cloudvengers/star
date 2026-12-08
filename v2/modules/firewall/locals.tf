# -----------------------------------------------------------------------------
# 방화벽 규칙의 주소 및 우선순위
# -----------------------------------------------------------------------------

locals {
  business_prefix_names = toset(flatten([
    for rule in var.firewall_business_rules : [
      for address in [rule.source, rule.destination] : trimprefix(address, "@") if startswith(address, "@")
    ]
  ]))

  alert_prefix_names = toset(startswith(var.firewall_alert_source, "@") ? [trimprefix(var.firewall_alert_source, "@")] : [])

  firewall_priorities = concat(values(var.firewall_group_priorities), [for group in values(var.firewall_managed_groups) : group.priority])

  spoke_addresses = join(",", var.spoke_cidrs)

  ssm_addresses = join(",", [for eni in data.aws_network_interface.firewall_ssm : eni.private_ip])
}

# -----------------------------------------------------------------------------
# 업무 트래픽 허용 규칙
# -----------------------------------------------------------------------------

locals {
  domain_options = {
    for index, rule in var.firewall_business_rules : index => (
      rule.protocol == "http" ?
      "flow:to_server; http.host; content:\"${lower(rule.domain)}\"; startswith; endswith; " :
      "flow:to_server; tls.sni; content:\"${rule.domain}\"; startswith; endswith; nocase; "
    ) if rule.domain != null
  }

  business_rules = [for index, rule in var.firewall_business_rules : join(" ", [
    "pass ${rule.protocol}",
    "${rule.source} ${rule.source_port}",
    rule.direction,
    "${rule.destination} ${rule.destination_port}",
    "(${lookup(local.domain_options, tostring(index), "")}sid:${2000001 + index};)"
  ])]
}

# -----------------------------------------------------------------------------
# 로그 그룹 이름
# -----------------------------------------------------------------------------

locals {
  log_group_names = {
    for type in ["flow", "alert", "tls"] : type => "/${var.project_name}/egress-fw/${type}"
  }
}
