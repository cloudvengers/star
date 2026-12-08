# -----------------------------------------------------------------------------
# 네트워크 흐름 로그
# -----------------------------------------------------------------------------

# 대상별 네트워크 흐름 로그 저장 그룹
resource "aws_cloudwatch_log_group" "network_flow" {
  for_each = var.network_flow_logs.groups

  name              = each.key
  retention_in_days = each.value
  kms_key_id        = var.logs_kms_key_arn
}

# Flow Logs 서비스의 CloudWatch 로그 전송 역할
resource "aws_iam_role" "network_flow" {
  name_prefix = "network-flow-"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "vpc-flow-logs.amazonaws.com" }
      Condition = {
        StringEquals = { "aws:SourceAccount" = var.account_id }
        ArnLike      = { "aws:SourceArn" = "arn:${var.partition}:ec2:${var.aws_region}:${var.account_id}:vpc-flow-log/*" }
      }
    }]
  })
}

# Flow Logs 전송 역할의 로그 스트림 쓰기 권한
resource "aws_iam_role_policy" "network_flow_publish" {
  name = "publish-network-flows"
  role = aws_iam_role.network_flow.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = "logs:DescribeLogGroups", Resource = "*" },
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:DescribeLogStreams", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = local.flow_access_arns
      }
    ]
  })
}

# 지정한 IAM 역할의 흐름 로그 읽기 권한
resource "aws_iam_role_policy" "network_flow_read" {
  for_each = var.network_flow_logs.reader_role_names

  name = "${var.project_name}-read-network-flows"
  role = each.value
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [{ Effect = "Allow", Action = var.log_reader_actions, Resource = local.flow_access_arns }],
      var.logs_kms_key_arn == null ? [] : [{
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = var.logs_kms_key_arn
        Condition = {
          StringEquals = { "kms:ViaService" = "logs.${var.aws_region}.amazonaws.com" }
          ArnEquals    = { "kms:EncryptionContext:aws:logs:arn" = local.flow_log_arns }
        }
      }]
    )
  })
}

# Transit Gateway 또는 연결별 흐름 로그
resource "aws_flow_log" "tgw" {
  for_each   = var.network_flow_logs.tgw
  depends_on = [aws_iam_role_policy.network_flow_publish]

  transit_gateway_id            = each.key == "gateway" ? var.observation_tgw_ids.gateway : null
  transit_gateway_attachment_id = each.key == "gateway" ? null : var.observation_tgw_ids[each.key]
  max_aggregation_interval      = 60
  log_destination_type          = "cloud-watch-logs"
  log_destination               = aws_cloudwatch_log_group.network_flow[each.value].arn
  iam_role_arn                  = aws_iam_role.network_flow.arn
}

# 리전 NAT 게이트웨이의 주소·포트 변환 흐름 로그
resource "aws_flow_log" "regional_nat" {
  depends_on = [aws_iam_role_policy.network_flow_publish]

  regional_nat_gateway_id = var.nat_gateway_id
  traffic_type            = var.network_flow_logs.regional_nat.traffic_type
  log_format              = "$${resource-id} $${srcaddr} $${dstaddr} $${pkt-srcaddr} $${pkt-dstaddr} $${srcport} $${dstport} $${protocol} $${start} $${end} $${flow-direction} $${log-status}"
  log_destination_type    = "cloud-watch-logs"
  log_destination         = aws_cloudwatch_log_group.network_flow[var.network_flow_logs.regional_nat.log_group].arn
  iam_role_arn            = aws_iam_role.network_flow.arn
}

# 선택한 VPC·서브넷·네트워크 인터페이스의 흐름 로그
resource "aws_flow_log" "user" {
  for_each   = var.network_flow_logs.user
  depends_on = [aws_iam_role_policy.network_flow_publish]

  vpc_id               = startswith(each.key, "vpc.") ? var.flow_user_ids[each.key] : null
  subnet_id            = startswith(each.key, "subnet.") ? var.flow_user_ids[each.key] : null
  eni_id               = startswith(each.key, "eni.") ? var.flow_user_ids[each.key] : null
  traffic_type         = each.value.traffic_type
  log_format           = "$${interface-id} $${srcaddr} $${dstaddr} $${srcport} $${dstport} $${protocol} $${start} $${end} $${flow-direction} $${action} $${log-status}"
  log_destination_type = "cloud-watch-logs"
  log_destination      = aws_cloudwatch_log_group.network_flow[each.value.log_group].arn
  iam_role_arn         = aws_iam_role.network_flow.arn
}
