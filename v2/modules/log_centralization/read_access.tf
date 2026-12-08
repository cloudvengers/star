# -----------------------------------------------------------------------------
# 중앙 로그 조회 권한
# -----------------------------------------------------------------------------

# 배포 주체가 사용할 중앙 로그 조회 역할
resource "aws_iam_role" "network_log_reader" {
  name_prefix = "${substr(var.project_name, 0, 24)}-logs-reader-"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { AWS = var.reader_principal_arn }
      Action    = "sts:AssumeRole"
    }]
  })
}

# 중앙 조회 역할의 프로젝트 로그 읽기 권한
resource "aws_iam_role_policy" "network_log_reader" {
  name   = "read-project-network-logs"
  role   = aws_iam_role.network_log_reader.id
  policy = local.reader_policy
}

# 지정한 기존 역할에 부여할 프로젝트 로그 읽기 권한
resource "aws_iam_role_policy" "additional_network_reader" {
  for_each = var.network_log_centralization.reader_role_names

  name   = "${var.project_name}-read-network-logs"
  role   = each.value
  policy = local.reader_policy
}
