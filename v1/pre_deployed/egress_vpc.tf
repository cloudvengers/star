# 퍼블릭 서브넷과 가용 영역 단위 NAT 게이트웨이를 갖춘 송신 VPC
module "egress_vpc" {
  source = "./modules/egress_vpc"

  availability_zone = var.availability_zone
  egress_vpc_cidr   = var.egress_vpc_cidr
  project_name      = var.project_name
}
