# -----------------------------------------------------------------------------
# VPC 구성
# -----------------------------------------------------------------------------

# Spoke별 워크로드 VPC와 EC2 인스턴스
module "spoke" {
  for_each = local.spoke_cidrs
  source   = "./modules/spoke"

  ami_id                      = data.aws_ssm_parameter.amazon_linux_ami.value
  availability_zone           = var.availability_zone
  egress_vpc_cidr             = var.egress_vpc_cidr
  firewall_ca_certificate_pem = module.firewall_ca.certificate_pem
  instance_type               = var.instance_type
  spoke_icmp_source_cidr      = var.spoke_icmp_source_cidr
  project_name                = var.project_name
  spoke_name                  = replace(each.key, "_", "-")
  vpc_cidr                    = each.value
}

# Spoke에서 공유하는 Systems Manager 엔드포인트와 DNS
module "shared_services" {
  source = "./modules/shared_services"

  availability_zone = var.availability_zone
  aws_region        = var.aws_region
  project_name      = var.project_name
  spoke_cidrs       = local.spoke_cidrs
  spoke_vpc_ids     = { for key, spoke in module.spoke : key => spoke.vpc_id }
  vpc_cidr          = var.shared_services_vpc_cidr
}

# 인터넷 송신용 VPC와 리전 NAT 게이트웨이
module "egress_vpc" {
  source = "./modules/egress_vpc"

  availability_zone = var.availability_zone
  egress_vpc_cidr   = var.egress_vpc_cidr
  project_name      = var.project_name
}

# -----------------------------------------------------------------------------
# 방화벽 및 TLS 검사
# -----------------------------------------------------------------------------

# TLS 검사용 인증 기관과 인증서
module "firewall_ca" {
  source = "./modules/firewall_ca"

  project_name = var.project_name
}

# Transit Gateway 방화벽과 트래픽 검사 정책
module "firewall" {
  source = "./modules/firewall"

  availability_zone_id                = data.aws_availability_zone.selected.zone_id
  aws_region                          = var.aws_region
  endpoint_eni_ids                    = module.shared_services.endpoint_eni_ids
  firewall_alert_source               = var.firewall_alert_source
  firewall_alert_rules_file           = var.firewall_alert_rules_file
  firewall_atd_deep_threat_inspection = var.firewall_atd_deep_threat_inspection
  firewall_business_rules             = var.firewall_business_rules
  firewall_group_priorities           = var.firewall_group_priorities
  firewall_managed_groups             = var.firewall_managed_groups
  firewall_prefix_lists               = local.firewall_prefix_lists
  firewall_tls_inspection = merge(var.firewall_tls_inspection, {
    scopes                    = local.tls_scopes
    certificate_authority_arn = var.firewall_tls_inspection.direction == "INBOUND" ? null : module.firewall_ca.certificate_arn
  })
  firewall_tls_log_retention_days = var.firewall_tls_log_retention_days
  home_net_cidrs                  = var.home_net_cidrs
  log_retention_days              = var.log_retention_days
  logs_kms_key_arn                = module.log_centralization.kms_key_arn
  project_name                    = var.project_name
  spoke_cidrs                     = values(local.spoke_cidrs)
  transit_gateway_id              = module.transit_gateway.attached_gateway_id
}

# -----------------------------------------------------------------------------
# Transit Gateway 및 라우팅
# -----------------------------------------------------------------------------

# Spoke·공유 서비스·송신 VPC 간 Transit Gateway 연결
module "transit_gateway" {
  source = "./modules/transit_gateway"

  project_name = var.project_name
  vpc_attachments = merge(
    { for key, spoke in module.spoke : key => { vpc_id = spoke.vpc_id, subnet_id = spoke.tgw_subnet_id } },
    {
      egress          = { vpc_id = module.egress_vpc.vpc_id, subnet_id = module.egress_vpc.tgw_subnet_id }
      shared_services = { vpc_id = module.shared_services.vpc_id, subnet_id = module.shared_services.tgw_subnet_id }
    }
  )
}

# 방화벽을 경유하는 송신·반환 경로
module "routing" {
  depends_on = [module.transit_gateway]
  source     = "./modules/routing"

  attachment_ids           = module.transit_gateway.attachment_ids
  endpoint_route_table_id  = module.shared_services.endpoint_route_table_id
  firewall_attachment_id   = module.firewall.firewall_tgw_attachment_id
  nat_route_table_id       = module.egress_vpc.nat_route_table_id
  route_table_ids          = module.transit_gateway.route_table_ids
  spoke_cidrs              = local.spoke_cidrs
  transit_gateway_id       = module.transit_gateway.transit_gateway_id
  workload_route_table_ids = { for key, spoke in module.spoke : key => spoke.workload_route_table_id }
}

# -----------------------------------------------------------------------------
# 네트워크 로그 및 모니터링
# -----------------------------------------------------------------------------

# 네트워크 로그 암호화와 중앙 조회 권한
module "log_centralization" {
  source = "./modules/log_centralization"

  account_id                 = data.aws_caller_identity.observability.account_id
  aws_region                 = var.aws_region
  log_group_names            = local.project_log_group_names
  log_reader_actions         = local.log_reader_actions
  network_log_centralization = var.network_log_centralization
  partition                  = data.aws_partition.observability.partition
  project_name               = var.project_name
  reader_principal_arn       = data.aws_iam_session_context.deployment.issuer_arn
}

# 흐름 로그, 네트워크 경보, 방화벽 구성 기록 및 도달 가능성 분석
module "observability" {
  depends_on = [module.routing, module.shared_services, module.spoke, module.egress_vpc]
  source     = "./modules/observability"

  account_id                       = data.aws_caller_identity.observability.account_id
  partition                        = data.aws_partition.observability.partition
  analysis_endpoints               = local.analysis_endpoints
  aws_region                       = var.aws_region
  firewall_config                  = var.firewall_config
  firewall_config_service_role_arn = var.firewall_config.role_type == "service_linked" ? one(data.aws_iam_roles.firewall_config[0].arns) : null
  flow_user_ids                    = local.flow_user_ids
  log_reader_actions               = local.log_reader_actions
  logs_kms_key_arn                 = module.log_centralization.kms_key_arn
  nat_gateway_id                   = module.egress_vpc.nat_gateway_id
  network_alarm_policy             = local.network_alarm_policy
  network_analysis_paths           = var.network_analysis_paths
  network_flow_logs                = local.network_flow_logs
  observation_tgw_ids              = local.observation_tgw_ids
  project_name                     = var.project_name
}
