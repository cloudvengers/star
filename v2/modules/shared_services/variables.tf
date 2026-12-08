# -----------------------------------------------------------------------------
# 공유 서비스 VPC
# -----------------------------------------------------------------------------

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  nullable    = false
}

variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  nullable    = false
}

variable "availability_zone" {
  description = "Availability Zone for deployment"
  type        = string
  nullable    = false
}

variable "vpc_cidr" {
  description = "IPv4 /16 for the shared services VPC."
  type        = string
  nullable    = false
}

# -----------------------------------------------------------------------------
# Spoke 접근 및 DNS 연결
# -----------------------------------------------------------------------------

variable "spoke_cidrs" {
  description = "IPv4 CIDR by spoke key."
  type        = map(string)
  nullable    = false
}

variable "spoke_vpc_ids" {
  description = "VPC ID by spoke key."
  type        = map(string)
  nullable    = false
}
