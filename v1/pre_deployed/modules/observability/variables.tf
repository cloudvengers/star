variable "account_id" {
  description = "AWS account ID used in network logging and alarm policies."
  type        = string
  nullable    = false
}

variable "analysis_endpoints" {
  description = "Project-managed endpoint IDs keyed by analysis target."
  type        = map(string)
  nullable    = false
}

variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  nullable    = false
}

variable "flow_user_ids" {
  description = "Project-managed VPC, subnet and network interface IDs keyed by vpc.*, subnet.* and eni.* targets."
  type        = map(string)
  nullable    = false
}

variable "log_reader_actions" {
  description = "CloudWatch Logs actions granted to reader roles."
  type        = list(string)
  nullable    = false
}

variable "logs_kms_key_arn" {
  description = "Customer-managed KMS key for network logs and alarm notifications."
  type        = string
  default     = null
}

variable "nat_eni_id" {
  description = "Primary network interface ID of the zonal NAT gateway."
  type        = string
  nullable    = false
}

variable "nat_gateway_id" {
  description = "zonal NAT gateway ID."
  type        = string
  nullable    = false
}

variable "network_alarm_policy" {
  description = "TGW and zonal NAT alarm scopes, thresholds, evaluation, missing-data handling, and actions."
  nullable    = false
  type = object({
    tgw_targets         = set(string)
    zero_denominator    = string
    email_subscriptions = optional(set(string), [])
    alarms = map(object({
      threshold                 = number
      comparison                = string
      period                    = number
      evaluation_periods        = number
      datapoints_to_alarm       = number
      missing                   = string
      alarm_actions             = set(string)
      ok_actions                = set(string)
      insufficient_data_actions = set(string)
    }))
  })
}

variable "network_analysis_paths" {
  description = "Named static paths, their endpoints, protocol, optional destination port, and expected AWS Reachability Analyzer result."
  nullable    = false
  type = map(object({
    source             = string
    destination        = string
    protocol           = string
    destination_port   = optional(number)
    expected_reachable = bool
  }))
}

variable "network_flow_logs" {
  description = "Flow log destinations and retention, reader IAM roles, TGW scope, and zonal NAT and user-resource traffic selection."
  nullable    = false
  type = object({
    groups            = map(number)
    reader_role_names = set(string)
    tgw               = map(string)
    zonal_nat         = object({ log_group = string, traffic_type = string })
    user              = map(object({ log_group = string, traffic_type = string }))
  })
}

variable "observation_tgw_ids" {
  description = "Transit Gateway and attachment IDs by observation target."
  type        = map(string)
  nullable    = false
}

variable "partition" {
  description = "AWS partition used in IAM and logging ARNs."
  type        = string
  nullable    = false
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  nullable    = false
}
