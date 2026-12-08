# -----------------------------------------------------------------------------
# 로그 및 경보 암호화
# -----------------------------------------------------------------------------

# 네트워크 로그와 경보 알림 암호화용 고객 관리형 KMS 키
resource "aws_kms_key" "network_logs" {
  count = var.network_log_centralization.encryption == "CUSTOMER_MANAGED" ? 1 : 0

  description         = "${var.project_name} network log and alarm encryption"
  enable_key_rotation = true
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AccountKeyAdministration"
        Effect    = "Allow"
        Principal = { AWS = "arn:${var.partition}:iam::${var.account_id}:root" }
        Action    = "kms:*"
        Resource  = "*"
      },
      {
        Sid       = "ProjectLogEncryption"
        Effect    = "Allow"
        Principal = { Service = "logs.${var.aws_region}.amazonaws.com" }
        Action    = ["kms:Encrypt", "kms:Decrypt", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:DescribeKey"]
        Resource  = "*"
        Condition = { ArnEquals = { "kms:EncryptionContext:aws:logs:arn" = local.log_group_arns } }
      },
      {
        Sid       = "ProjectAlarmEncryption"
        Effect    = "Allow"
        Principal = { Service = "cloudwatch.amazonaws.com" }
        Action    = ["kms:Decrypt", "kms:GenerateDataKey*"]
        Resource  = "*"
        Condition = {
          StringEquals = { "aws:SourceAccount" = var.account_id }
          ArnLike      = { "aws:SourceArn" = "arn:${var.partition}:cloudwatch:${var.aws_region}:${var.account_id}:alarm:${var.project_name}-*" }
        }
      }
    ]
  })
}

# 프로젝트별 네트워크 로그 암호화 키 별칭
resource "aws_kms_alias" "network_logs" {
  count = length(aws_kms_key.network_logs)

  name          = "alias/${var.project_name}-network-logs"
  target_key_id = aws_kms_key.network_logs[count.index].key_id
}
