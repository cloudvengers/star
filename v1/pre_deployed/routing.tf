# 방화벽을 경유하는 송신·반환 경로
module "routing" {
  source = "./modules/routing"

  attached_gateway_ids     = module.transit_gateway.attached_gateway_ids
  attachment_ids           = module.transit_gateway.attachment_ids
  firewall_attachment_id   = module.firewall.firewall_tgw_attachment_id
  public_route_table_id    = module.egress_vpc.public_route_table_id
  route_table_ids          = module.transit_gateway.route_table_ids
  spoke_cidrs              = local.spoke_cidrs
  workload_route_table_ids = { for key, spoke in module.spoke : key => spoke.workload_route_table_id }
}
