variable "availability_zone_id" {
  description = "Availability Zone ID for the firewall attachment."
  type        = string
  nullable    = false
}

variable "home_net_cidrs" {
  description = "HOME_NET CIDRs for the firewall policy."
  type        = list(string)
  nullable    = false
}

variable "log_retention_days" {
  description = "Retention in days for firewall flow and alert logs."
  type        = number
  nullable    = false
}

variable "logs_kms_key_arn" {
  description = "Customer-managed key for firewall flow and alert logs."
  type        = string
  default     = null
}

variable "project_name" {
  description = "Project name used for resource naming."
  type        = string
  nullable    = false
}

variable "transit_gateway_id" {
  description = "Transit Gateway ID after the egress VPC attachment is available."
  type        = string
  nullable    = false
}
