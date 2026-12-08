# -----------------------------------------------------------------------------
# 배포 환경
# -----------------------------------------------------------------------------

variable "project_name" {
  description = "Project name used for resource naming."
  type        = string
  nullable    = false
}

variable "account_id" {
  description = "Account containing all project network logs."
  type        = string
  nullable    = false
}

variable "partition" {
  description = "AWS partition for project IAM, log and KMS policies."
  type        = string
  nullable    = false
}

variable "aws_region" {
  description = "Single deployment Region."
  type        = string
  nullable    = false
}

# -----------------------------------------------------------------------------
# 로그 암호화 및 조회 권한
# -----------------------------------------------------------------------------

variable "network_log_centralization" {
  description = "Encryption mode and additional existing reader roles in this account."
  type = object({
    encryption        = string
    reader_role_names = set(string)
  })
  nullable = false
}

variable "log_group_names" {
  description = "Exact source log groups managed and read centrally without replication."
  type        = set(string)
  nullable    = false
}

variable "log_reader_actions" {
  description = "CloudWatch Logs read and query actions."
  type        = list(string)
  nullable    = false
}

variable "reader_principal_arn" {
  description = "Current deployment IAM user or role allowed to assume the project log reader."
  type        = string
  nullable    = false
}
