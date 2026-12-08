locals {
  log_group_arns  = [for name in var.log_group_names : "arn:${var.partition}:logs:${var.aws_region}:${var.account_id}:log-group:${name}"]
  log_access_arns = flatten([for arn in local.log_group_arns : [arn, "${arn}:*"]])
  reader_policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat([
      { Effect = "Allow", Action = "logs:DescribeLogGroups", Resource = "*" },
      { Effect = "Allow", Action = var.log_reader_actions, Resource = local.log_access_arns }
      ], var.network_log_centralization.encryption == "CUSTOMER_MANAGED" ? [{
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = aws_kms_key.network_logs[0].arn
        Condition = {
          StringEquals = { "kms:ViaService" = "logs.${var.aws_region}.amazonaws.com" }
          ArnEquals    = { "kms:EncryptionContext:aws:logs:arn" = local.log_group_arns }
        }
    }] : [])
  })
}
