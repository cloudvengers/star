variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z]{2}(-[a-z0-9]+)+-[0-9]+$", var.aws_region))
    error_message = "Enter an AWS Region code."
  }
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  nullable    = false
  default     = "tgw-attached-fw"

  validation {
    condition     = can(regex("^[A-Za-z0-9-]{1,51}$", var.project_name))
    error_message = "Use 1 to 51 letters, digits, or hyphens for project_name."
  }
}

variable "availability_zone" {
  description = "Availability Zone for deployment"
  type        = string
  nullable    = false

  validation {
    condition     = startswith(var.availability_zone, var.aws_region) && can(regex("^[a-z]$", trimprefix(var.availability_zone, var.aws_region)))
    error_message = "Enter a standard Availability Zone name in aws_region (region code followed by one lowercase letter)."
  }
}

variable "spoke_a_vpc_cidr" {
  description = "CIDR block for Spoke A VPC"
  type        = string
  nullable    = false
  default     = "10.1.0.0/16"

  validation {
    condition = try(
      can(cidrnetmask(var.spoke_a_vpc_cidr)) &&
      "${cidrhost(var.spoke_a_vpc_cidr, 0)}/16" == var.spoke_a_vpc_cidr &&
      !can(regex(local.reserved_vpc_prefix, var.spoke_a_vpc_cidr)),
      false
    )
    error_message = "Enter a canonical IPv4 /16 network address outside AWS-reserved VPC ranges for spoke_a_vpc_cidr."
  }
}

variable "spoke_b_vpc_cidr" {
  description = "CIDR block for Spoke B VPC"
  type        = string
  nullable    = false
  default     = "10.2.0.0/16"

  validation {
    condition = try(
      can(cidrnetmask(var.spoke_b_vpc_cidr)) &&
      "${cidrhost(var.spoke_b_vpc_cidr, 0)}/16" == var.spoke_b_vpc_cidr &&
      !can(regex(local.reserved_vpc_prefix, var.spoke_b_vpc_cidr)),
      false
    )
    error_message = "Enter a canonical IPv4 /16 network address outside AWS-reserved VPC ranges for spoke_b_vpc_cidr."
  }
}

variable "egress_vpc_cidr" {
  description = "CIDR block for Egress VPC"
  type        = string
  nullable    = false
  default     = "100.64.0.0/16"

  validation {
    condition = try(
      can(cidrnetmask(var.egress_vpc_cidr)) &&
      "${cidrhost(var.egress_vpc_cidr, 0)}/16" == var.egress_vpc_cidr &&
      !can(regex(local.reserved_vpc_prefix, var.egress_vpc_cidr)),
      false
    )
    error_message = "Enter a canonical IPv4 /16 network address outside AWS-reserved VPC ranges for egress_vpc_cidr."
  }

  validation {
    condition     = length(distinct([var.spoke_a_vpc_cidr, var.spoke_b_vpc_cidr, var.egress_vpc_cidr])) == 3
    error_message = "The two spoke VPCs and the egress VPC must use three different /16 networks."
  }
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  nullable    = false
  default     = 30

  validation {
    condition     = contains(local.observation_retention_days, var.log_retention_days)
    error_message = "Use a supported CloudWatch Logs retention period in days, or 0 to retain events indefinitely."
  }
}

variable "home_net_cidrs" {
  description = "HOME_NET CIDR blocks for firewall policy"
  type        = list(string)
  nullable    = false
  default     = ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"]

  validation {
    condition     = length(var.home_net_cidrs) > 0 && alltrue([for cidr in var.home_net_cidrs : can(cidrhost(cidr, 0))])
    error_message = "Provide at least one valid IPv4 or IPv6 CIDR for HOME_NET."
  }
}

variable "instance_type" {
  description = "EC2 instance type compatible with the x86_64 Amazon Linux 2023 AMI in the selected AZ"
  type        = string
  default     = "t2.micro"
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9-]+[.][a-z0-9-]+$", var.instance_type))
    error_message = "Enter an EC2 instance type in family.size form."
  }
}

variable "network_alarm_policy" {
  description = "TGW and zonal NAT alarm scopes and evaluation. Terraform creates the SNS topic and connects alarm and recovery notifications."
  nullable    = false
  type = object({
    tgw_targets         = optional(set(string), ["gateway"])
    zero_denominator    = optional(string, "missing")
    email_subscriptions = optional(set(string), [])
    alarms = optional(map(object({
      threshold                 = number
      comparison                = optional(string, "GreaterThanThreshold")
      period                    = optional(number, 60)
      evaluation_periods        = optional(number, 3)
      datapoints_to_alarm       = optional(number, 2)
      missing                   = optional(string, "notBreaching")
      alarm_actions             = optional(set(string), [])
      ok_actions                = optional(set(string), [])
      insufficient_data_actions = optional(set(string), [])
      })), {
      no_route        = { threshold = 0 }
      blackhole       = { threshold = 0 }
      port_allocation = { threshold = 0 }
      drop_percent    = { threshold = 0.01 }
    })
  })
  default = {}

  validation {
    condition = (
      length(var.network_alarm_policy.tgw_targets) > 0 &&
      alltrue([for key in var.network_alarm_policy.tgw_targets : contains(keys(local.observation_tgw_ids), key)]) &&
      contains(["missing", "zero"], var.network_alarm_policy.zero_denominator) &&
      alltrue([for email in var.network_alarm_policy.email_subscriptions : can(regex("^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$", email))])
    )
    error_message = "Provide supported TGW targets, missing or zero for an empty denominator, and valid subscription email addresses."
  }

  validation {
    condition = (
      toset(keys(var.network_alarm_policy.alarms)) == toset(["no_route", "blackhole", "port_allocation", "drop_percent"]) &&
      alltrue([for a in var.network_alarm_policy.alarms :
        a.period >= 60 && a.period % 60 == 0 &&
        a.evaluation_periods >= 1 && floor(a.evaluation_periods) == a.evaluation_periods &&
        a.datapoints_to_alarm >= 1 && floor(a.datapoints_to_alarm) == a.datapoints_to_alarm && a.datapoints_to_alarm <= a.evaluation_periods &&
        contains(["GreaterThanThreshold", "GreaterThanOrEqualToThreshold", "LessThanThreshold", "LessThanOrEqualToThreshold"], a.comparison) &&
        contains(["missing", "ignore", "breaching", "notBreaching"], a.missing)
      ])
    )
    error_message = "Set all four alarm policies, whole-minute periods, integer M/N (1 <= M <= N), a threshold comparison and a supported missing-data value."
  }
}

variable "network_analysis_paths" {
  description = "Named Reachability Analyzer paths between project endpoint keys, with protocol, optional destination port and expected reachability."
  nullable    = false
  type = map(object({
    source             = string
    destination        = string
    protocol           = string
    destination_port   = optional(number)
    expected_reachable = bool
  }))

  default = {
    spoke_a_ssm         = { source = "instance.spoke_a", destination = "endpoint.spoke_a.ssm", protocol = "tcp", destination_port = 443, expected_reachable = true }
    spoke_a_ssmmessages = { source = "instance.spoke_a", destination = "endpoint.spoke_a.ssmmessages", protocol = "tcp", destination_port = 443, expected_reachable = true }
    spoke_b_ssm         = { source = "instance.spoke_b", destination = "endpoint.spoke_b.ssm", protocol = "tcp", destination_port = 443, expected_reachable = true }
    spoke_b_ssmmessages = { source = "instance.spoke_b", destination = "endpoint.spoke_b.ssmmessages", protocol = "tcp", destination_port = 443, expected_reachable = true }
    spoke_a_to_spoke_b  = { source = "instance.spoke_a", destination = "instance.spoke_b", protocol = "tcp", destination_port = 443, expected_reachable = false }
    spoke_b_to_spoke_a  = { source = "instance.spoke_b", destination = "instance.spoke_a", protocol = "tcp", destination_port = 443, expected_reachable = false }
  }

  validation {
    condition = length(var.network_analysis_paths) > 0 && alltrue([for path in var.network_analysis_paths :
      contains(["tcp", "udp"], path.protocol) && path.expected_reachable != null &&
      (path.destination_port == null ? true : path.destination_port >= 0 && path.destination_port <= 65535 && floor(path.destination_port) == path.destination_port) &&
      length(setsubtract([path.source, path.destination], keys(local.analysis_endpoints))) == 0
    ])
    error_message = "Supply at least one path between project endpoint keys such as instance.spoke_a and endpoint.spoke_a.ssm. Set tcp or udp, expected reachability and an optional integer port from 0 to 65535."
  }
}

variable "network_flow_logs" {
  description = "Flow log destinations and retention, additional reader roles, TGW scope and NAT traffic selection. Select VPCs, subnets and ENIs by project key. Relative group names use the project prefix. The central reader role is created automatically."
  nullable    = false
  type = object({
    groups            = map(number)
    reader_role_names = set(string)
    tgw               = map(string)
    zonal_nat         = object({ log_group = string, traffic_type = string })
    user              = map(object({ log_group = string, traffic_type = string }))
  })
  default = {
    groups            = { tgw = 30, nat = 30, spoke-a = 30, spoke-b = 30, egress = 30 }
    reader_role_names = []
    tgw               = { gateway = "tgw" }
    zonal_nat         = { log_group = "nat", traffic_type = "ALL" }
    user = {
      "vpc.spoke_a" = { log_group = "spoke-a", traffic_type = "ALL" }
      "vpc.spoke_b" = { log_group = "spoke-b", traffic_type = "ALL" }
      "vpc.egress"  = { log_group = "egress", traffic_type = "ALL" }
    }
  }

  validation {
    condition = (
      length(var.network_flow_logs.tgw) > 0 && length(var.network_flow_logs.user) > 0 &&
      alltrue([for key in keys(var.network_flow_logs.tgw) : contains(keys(local.observation_tgw_ids), key)]) &&
      alltrue([for key in keys(var.network_flow_logs.user) : contains(keys(local.flow_user_ids), key)]) &&
      alltrue([for target in concat([var.network_flow_logs.zonal_nat], values(var.network_flow_logs.user)) :
        contains(["ALL", "ACCEPT", "REJECT"], target.traffic_type)
      ])
    )
    error_message = "Choose at least one project TGW target and one project VPC, subnet or ENI key such as vpc.spoke_a. Select ALL, ACCEPT or REJECT for NAT and user targets."
  }

  validation {
    condition = (
      toset(keys(var.network_flow_logs.groups)) == toset(concat(
        values(var.network_flow_logs.tgw), [var.network_flow_logs.zonal_nat.log_group],
        [for target in var.network_flow_logs.user : target.log_group]
      )) &&
      alltrue([for name, days in var.network_flow_logs.groups :
        can(regex("^[a-zA-Z0-9/._#-]{1,512}$", name)) && !startswith(name, "aws/") &&
        contains(local.observation_retention_days, days)
      ])
    )
    error_message = "Each selected destination must have a valid log group name and supported retention period. Only declare selected groups."
  }

  validation {
    condition = alltrue([for name in keys(var.network_flow_logs.groups) :
      !contains(local.firewall_log_group_names, name) && (startswith(name, "/") || (
        length("${local.flow_log_group_prefix}${name}") <= 512 &&
        !contains(keys(var.network_flow_logs.groups), "${local.flow_log_group_prefix}${name}")
      ))
    ])
    error_message = "Flow log groups must have distinct names of up to 512 characters after adding the project prefix and must differ from firewall log group names."
  }
}

variable "network_log_centralization" {
  description = "Single-account network log management. Terraform creates the reader role and, by default, the KMS key. Source log groups retain their own retention settings without replication."
  type = object({
    encryption        = optional(string, "CUSTOMER_MANAGED")
    reader_role_names = optional(set(string), [])
  })
  default  = {}
  nullable = false

  validation {
    condition     = contains(["AWS_OWNED", "CUSTOMER_MANAGED"], var.network_log_centralization.encryption)
    error_message = "Use AWS_OWNED for service encryption or CUSTOMER_MANAGED for the Terraform-managed KMS key."
  }
}
