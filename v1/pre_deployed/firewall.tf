# Transit Gateway 직접 연결 방화벽과 경보 전용 정책
module "firewall" {
  source = "./modules/firewall"

  availability_zone_id = data.aws_availability_zone.selected.zone_id
  home_net_cidrs       = var.home_net_cidrs
  log_retention_days   = var.log_retention_days
  logs_kms_key_arn     = module.log_centralization.kms_key_arn
  project_name         = var.project_name
  transit_gateway_id   = module.transit_gateway.attached_gateway_ids.egress
}
