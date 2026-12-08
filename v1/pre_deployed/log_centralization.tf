# 로그 암호화 및 중앙 조회 권한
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
