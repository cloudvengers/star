# 네트워크 흐름 로그·경보·도달 가능성 분석
module "observability" {
  depends_on = [module.routing, module.spoke, module.egress_vpc]
  source     = "./modules/observability"

  account_id             = data.aws_caller_identity.observability.account_id
  partition              = data.aws_partition.observability.partition
  analysis_endpoints     = local.analysis_endpoints
  aws_region             = var.aws_region
  flow_user_ids          = local.flow_user_ids
  log_reader_actions     = local.log_reader_actions
  logs_kms_key_arn       = module.log_centralization.kms_key_arn
  nat_eni_id             = module.egress_vpc.nat_eni_id
  nat_gateway_id         = module.egress_vpc.nat_gateway_id
  network_alarm_policy   = var.network_alarm_policy
  network_analysis_paths = var.network_analysis_paths
  network_flow_logs      = local.network_flow_logs
  observation_tgw_ids    = local.observation_tgw_ids
  project_name           = var.project_name
}
