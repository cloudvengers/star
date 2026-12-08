# Spoke EC2용 Amazon Linux 2023 AMI 조회
data "aws_ssm_parameter" "amazon_linux_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# 방화벽 배치용 가용 영역 ID 조회
data "aws_availability_zone" "selected" {
  name = var.availability_zone
}

# 배포 계정 ID 및 호출자 ARN 조회
data "aws_caller_identity" "observability" {}

# 리소스 ARN 구성용 AWS 파티션 조회
data "aws_partition" "observability" {}

# 중앙 로그 조회 역할을 맡을 배포 주체 확인
data "aws_iam_session_context" "deployment" {
  arn = data.aws_caller_identity.observability.arn
}
