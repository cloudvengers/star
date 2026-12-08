# -----------------------------------------------------------------------------
# 배포 환경 조회
# -----------------------------------------------------------------------------

# Spoke EC2용 Amazon Linux 2023 AMI 조회
data "aws_ssm_parameter" "amazon_linux_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# 방화벽 배치에 사용할 가용 영역 ID 조회
data "aws_availability_zone" "selected" {
  name = var.availability_zone
}

# 배포 계정 ID와 호출자 ARN 조회
data "aws_caller_identity" "observability" {}

# IAM 정책 ARN에 사용할 AWS 파티션 조회
data "aws_partition" "observability" {}

# 중앙 로그 조회 역할을 맡을 배포 주체 확인
data "aws_iam_session_context" "deployment" {
  arn = data.aws_caller_identity.observability.arn
}

# 기존 AWS Config 서비스 연결 역할 조회
data "aws_iam_roles" "firewall_config" {
  count = var.firewall_config.role_type == "service_linked" ? 1 : 0

  name_regex  = "(?i)^awsserviceroleforconfig$"
  path_prefix = "/aws-service-role/config.amazonaws.com/"
}
