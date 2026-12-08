# Spoke별 EC2 워크로드와 전용 SSM 엔드포인트
module "spoke" {
  for_each = local.spoke_cidrs
  source   = "./modules/spoke"

  ami_id            = data.aws_ssm_parameter.amazon_linux_ami.value
  availability_zone = var.availability_zone
  aws_region        = var.aws_region
  egress_vpc_cidr   = var.egress_vpc_cidr
  instance_type     = var.instance_type
  project_name      = var.project_name
  spoke_name        = replace(each.key, "_", "-")
  vpc_cidr          = each.value
}
