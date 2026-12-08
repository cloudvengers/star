# 두 Spoke와 송신 VPC의 Transit Gateway 연결
module "transit_gateway" {
  source = "./modules/transit_gateway"

  project_name = var.project_name
  vpc_attachments = merge(
    { for key, spoke in module.spoke : key => { vpc_id = spoke.vpc_id, subnet_id = spoke.tgw_subnet_id } },
    { egress = { vpc_id = module.egress_vpc.vpc_id, subnet_id = module.egress_vpc.tgw_subnet_id } }
  )
}
