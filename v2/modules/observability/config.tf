# -----------------------------------------------------------------------------
# AWS Config 이력 저장소
# -----------------------------------------------------------------------------

# AWS Config 방화벽 구성 이력 저장 버킷
resource "aws_s3_bucket" "firewall_config" {
  bucket        = var.firewall_config.bucket_name
  bucket_prefix = var.firewall_config.bucket_name == null ? "${substr(lower(var.project_name), 0, 24)}-config-" : null
}

# 구성 이력 버킷의 퍼블릭 액세스 차단
resource "aws_s3_bucket_public_access_block" "firewall_config" {
  bucket = aws_s3_bucket.firewall_config.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# 구성 이력 객체의 기본 서버 측 암호화
resource "aws_s3_bucket_server_side_encryption_configuration" "firewall_config" {
  bucket = aws_s3_bucket.firewall_config.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# AWS Config의 버킷 쓰기 권한과 비암호화 전송 차단
resource "aws_s3_bucket_policy" "firewall_config" {
  bucket = aws_s3_bucket.firewall_config.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { Service = "config.amazonaws.com" }
        Action    = ["s3:GetBucketAcl", "s3:ListBucket"]
        Resource  = aws_s3_bucket.firewall_config.arn
        Condition = local.config_conditions
      },
      {
        Effect    = "Allow"
        Principal = { Service = "config.amazonaws.com" }
        Action    = "s3:PutObject"
        Resource  = local.config_delivery_prefix
        Condition = merge(local.config_conditions, {
          StringEquals = merge(local.config_conditions.StringEquals, { "s3:x-amz-acl" = "bucket-owner-full-control" })
        })
      },
      {
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource  = [aws_s3_bucket.firewall_config.arn, "${aws_s3_bucket.firewall_config.arn}/*"]
        Condition = { Bool = { "aws:SecureTransport" = "false" } }
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# AWS Config 실행 권한
# -----------------------------------------------------------------------------

# 기존 역할이 없을 때 사용할 AWS Config 서비스 연결 역할
resource "aws_iam_service_linked_role" "firewall_config" {
  count = var.firewall_config.role_type == "service_linked" && var.firewall_config_service_role_arn == null ? 1 : 0

  aws_service_name = "config.amazonaws.com"
}

# 고객 관리형 구성을 위한 AWS Config 기록 역할
resource "aws_iam_role" "firewall_config" {
  count = var.firewall_config.role_type == "customer" ? 1 : 0

  name_prefix = "firewall-config-"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "config.amazonaws.com" }
      Action    = "sts:AssumeRole"
      Condition = local.config_conditions
    }]
  })
}

# AWS Config 기록 역할의 리소스 구성 조회 권한
resource "aws_iam_role_policy_attachment" "firewall_config_record" {
  count = length(aws_iam_role.firewall_config)

  role       = aws_iam_role.firewall_config[count.index].name
  policy_arn = "arn:${var.partition}:iam::aws:policy/service-role/AWS_ConfigRole"
}

# AWS Config 기록 역할의 S3 이력 전송 권한
resource "aws_iam_role_policy" "firewall_config_deliver" {
  count = length(aws_iam_role.firewall_config)

  name = "deliver-network-configuration"
  role = aws_iam_role.firewall_config[count.index].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = ["s3:GetBucketAcl", "s3:ListBucket"], Resource = aws_s3_bucket.firewall_config.arn },
      {
        Effect    = "Allow"
        Action    = ["s3:PutObject", "s3:PutObjectAcl"]
        Resource  = local.config_delivery_prefix
        Condition = { StringEquals = { "s3:x-amz-acl" = "bucket-owner-full-control" } }
      }
    ]
  })
}

# -----------------------------------------------------------------------------
# 방화벽 구성 기록 및 규정 준수 검사
# -----------------------------------------------------------------------------

# 방화벽 관련 리소스의 구성 변경 기록기
resource "aws_config_configuration_recorder" "firewall" {
  depends_on = [aws_iam_role_policy_attachment.firewall_config_record, aws_iam_role_policy.firewall_config_deliver]

  name = "${var.project_name}-firewall"
  role_arn = var.firewall_config.role_type == "customer" ? one(aws_iam_role.firewall_config[*].arn) : (
    var.firewall_config_service_role_arn != null ? var.firewall_config_service_role_arn : one(aws_iam_service_linked_role.firewall_config[*].arn)
  )

  recording_group {
    all_supported  = false
    resource_types = var.firewall_config.resource_types
  }
}

# AWS Config 구성 이력의 S3 전송 채널
resource "aws_config_delivery_channel" "firewall" {
  depends_on = [aws_config_configuration_recorder.firewall, aws_s3_bucket_policy.firewall_config, aws_s3_bucket_public_access_block.firewall_config, aws_s3_bucket_server_side_encryption_configuration.firewall_config]

  name           = "${var.project_name}-firewall"
  s3_bucket_name = aws_s3_bucket.firewall_config.bucket
}

# 전송 채널 준비 후 구성 기록 활성화
resource "aws_config_configuration_recorder_status" "firewall" {
  depends_on = [aws_config_delivery_channel.firewall]

  name       = aws_config_configuration_recorder.firewall.name
  is_enabled = true
}

# 방화벽 흐름·경보 로그 활성화 여부 검사
resource "aws_config_config_rule" "firewall_logging" {
  depends_on = [aws_config_configuration_recorder_status.firewall]

  name             = "${var.project_name}-firewall-logging"
  input_parameters = jsonencode({ logType = "both" })

  source {
    owner             = "AWS"
    source_identifier = "NETFW_LOGGING_ENABLED"
  }
}

# 방화벽 삭제 보호 활성화 여부 검사
resource "aws_config_config_rule" "firewall_deletion_protection" {
  depends_on = [aws_config_configuration_recorder_status.firewall]

  name = "${var.project_name}-firewall-deletion-protection"

  source {
    owner             = "AWS"
    source_identifier = "NETFW_DELETION_PROTECTION_ENABLED"
  }

  scope {
    compliance_resource_types = ["AWS::NetworkFirewall::Firewall"]
  }
}
