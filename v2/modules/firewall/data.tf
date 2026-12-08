# -----------------------------------------------------------------------------
# 방화벽 규칙용 AWS 정보 조회
# -----------------------------------------------------------------------------

# AWS 관리형 방화벽 규칙 그룹 ARN의 파티션 조회
data "aws_partition" "firewall" {}

# SSM 허용 규칙에 사용할 엔드포인트 사설 IP 조회
data "aws_network_interface" "firewall_ssm" {
  for_each = var.endpoint_eni_ids

  id = each.value
}
