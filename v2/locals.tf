# -----------------------------------------------------------------------------
# VPC 주소
# -----------------------------------------------------------------------------

locals {
  # VPC 주소에서 제외할 대역: 0/8, 루프백, 링크 로컬, 멀티캐스트
  reserved_vpc_prefix = "^(0[.]|127[.]|169[.]254[.]|22[4-9][.]|23[0-9][.])"

  spoke_cidrs = {
    spoke_a = var.spoke_a_vpc_cidr
    spoke_b = var.spoke_b_vpc_cidr
  }
}

# -----------------------------------------------------------------------------
# 방화벽 주소 및 TLS 검사
# -----------------------------------------------------------------------------

locals {
  firewall_prefix_lists = var.firewall_prefix_lists != null ? var.firewall_prefix_lists : {
    SpokeSources = {
      address_family = "IPv4"
      max_entries    = length(local.spoke_cidrs)
      cidrs          = toset(values(local.spoke_cidrs))
    }
  }

  firewall_prefix_references = [for name in keys(local.firewall_prefix_lists) : "@${name}"]

  tls_scopes = [for scope in var.firewall_tls_inspection.scopes : merge(scope, {
    sources = coalesce(scope.sources, toset(values(local.spoke_cidrs)))
  })]
}

# -----------------------------------------------------------------------------
# 로그 그룹 및 수집 설정
# -----------------------------------------------------------------------------

locals {
  observation_retention_days = [0, 1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653]

  log_reader_actions = ["logs:DescribeLogStreams", "logs:FilterLogEvents", "logs:GetLogEvents", "logs:StartQuery", "logs:GetQueryResults"]

  flow_log_group_prefix = "/${var.project_name}/network/flow/"

  flow_log_group_names = {
    for name in keys(var.network_flow_logs.groups) : name => startswith(name, "/") ? name : "${local.flow_log_group_prefix}${name}"
  }

  network_flow_logs = {
    reader_role_names = var.network_flow_logs.reader_role_names
    groups            = { for name, days in var.network_flow_logs.groups : local.flow_log_group_names[name] => days }
    tgw               = { for target, group in var.network_flow_logs.tgw : target => local.flow_log_group_names[group] }
    regional_nat = {
      log_group    = local.flow_log_group_names[var.network_flow_logs.regional_nat.log_group]
      traffic_type = var.network_flow_logs.regional_nat.traffic_type
    }
    user = { for target, log in var.network_flow_logs.user : target => {
      log_group    = local.flow_log_group_names[log.log_group]
      traffic_type = log.traffic_type
    } }
  }

  project_log_group_names = concat(values(local.flow_log_group_names), module.firewall.log_group_names)
}

# -----------------------------------------------------------------------------
# 흐름 로그 및 도달 가능성 분석 대상
# -----------------------------------------------------------------------------

locals {
  observation_eni_ids = merge(
    { for name, spoke in module.spoke : "eni.${name}" => spoke.instance_eni_id },
    { for name, id in module.shared_services.endpoint_eni_ids : "eni.${name}" => id }
  )

  flow_user_ids = merge(
    {
      "vpc.egress"                       = module.egress_vpc.vpc_id
      "vpc.shared_services"              = module.shared_services.vpc_id
      "subnet.egress_tgw"                = module.egress_vpc.tgw_subnet_id
      "subnet.shared_services_tgw"       = module.shared_services.tgw_subnet_id
      "subnet.shared_services_endpoints" = module.shared_services.endpoint_subnet_id
    },
    { for name, spoke in module.spoke : "vpc.${name}" => spoke.vpc_id },
    { for name, spoke in module.spoke : "subnet.${name}_workload" => spoke.workload_subnet_id },
    { for name, spoke in module.spoke : "subnet.${name}_tgw" => spoke.tgw_subnet_id },
    local.observation_eni_ids
  )

  analysis_endpoints = merge(
    {
      "igw.egress"  = module.egress_vpc.internet_gateway_id
      "tgw.gateway" = module.transit_gateway.transit_gateway_id
    },
    { for name, spoke in module.spoke : "instance.${name}" => spoke.instance_id },
    { for name, id in module.shared_services.endpoint_ids : "endpoint.${name}" => id },
    local.observation_eni_ids
  )
}

# -----------------------------------------------------------------------------
# Transit Gateway 및 NAT 경보
# -----------------------------------------------------------------------------

locals {
  observation_tgw_ids = merge(module.transit_gateway.attachment_ids, {
    gateway  = module.transit_gateway.transit_gateway_id
    firewall = module.firewall.firewall_tgw_attachment_id
  })

  network_alarm_policy = merge(var.network_alarm_policy, {
    nat_zones = length(var.network_alarm_policy.nat_zones) > 0 ? var.network_alarm_policy.nat_zones : toset([var.availability_zone])
  })
}
