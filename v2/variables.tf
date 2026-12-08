# -----------------------------------------------------------------------------
# 배포 환경
# -----------------------------------------------------------------------------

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

variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z]{2}(-[a-z0-9]+)+-[0-9]+$", var.aws_region))
    error_message = "Enter an AWS Region code."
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

# -----------------------------------------------------------------------------
# VPC 주소 및 Spoke 인스턴스
# -----------------------------------------------------------------------------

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

variable "shared_services_vpc_cidr" {
  description = "IPv4 /16 for the shared services VPC."
  type        = string
  default     = "10.3.0.0/16"
  nullable    = false

  validation {
    condition = try(
      can(cidrnetmask(var.shared_services_vpc_cidr)) &&
      "${cidrhost(var.shared_services_vpc_cidr, 0)}/16" == var.shared_services_vpc_cidr &&
      !can(regex(local.reserved_vpc_prefix, var.shared_services_vpc_cidr)),
      false
    )
    error_message = "Use a canonical IPv4 /16 outside AWS-reserved VPC ranges."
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
    condition     = length(distinct([var.spoke_a_vpc_cidr, var.spoke_b_vpc_cidr, var.egress_vpc_cidr, var.shared_services_vpc_cidr])) == 4
    error_message = "Use distinct /16 networks for both spokes, egress and shared services."
  }
}

variable "spoke_icmp_source_cidr" {
  description = "IPv4 source CIDR allowed to send ICMP to spoke instances, in addition to the egress VPC."
  type        = string
  default     = null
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

# -----------------------------------------------------------------------------
# 방화벽 규칙 및 TLS 검사
# -----------------------------------------------------------------------------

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

variable "firewall_prefix_lists" {
  description = "IP sets used in firewall rules. By default, SpokeSources contains both spoke CIDRs."
  type = map(object({
    address_family = string
    max_entries    = number
    cidrs          = set(string)
  }))
  default = null

  validation {
    condition = var.firewall_prefix_lists == null ? true : length(var.firewall_prefix_lists) > 0 && alltrue([
      for name, list in var.firewall_prefix_lists : try(
        can(regex("^[A-Za-z][A-Za-z0-9]{0,31}$", name)) &&
        contains(["IPv4", "IPv6"], list.address_family) &&
        list.max_entries == floor(list.max_entries) && list.max_entries >= length(list.cidrs) && length(list.cidrs) > 0 &&
        alltrue([for cidr in list.cidrs :
          cidr == "${cidrhost(cidr, 0)}/${tonumber(split("/", cidr)[1])}" &&
          (strcontains(cidr, ":") == (list.address_family == "IPv6"))
        ]), false
      )
    ])
    error_message = "Provide named prefix lists with canonical CIDRs of the declared family and sufficient integer capacity."
  }
}

variable "firewall_alert_rules_file" {
  description = "Suricata alert template path, absolute or relative to the Terraform working directory. Omit to use the module policy."
  type        = string
  default     = null
}

variable "firewall_alert_source" {
  description = "Source for country and domain alerts. Use $HOME_NET or @prefixList."
  type        = string
  nullable    = false
  default     = "@SpokeSources"
  validation {
    condition     = var.firewall_alert_source == "$HOME_NET" || contains(local.firewall_prefix_references, var.firewall_alert_source)
    error_message = "Select $HOME_NET or an existing @prefixList for the alert source."
  }
}

variable "firewall_managed_groups" {
  description = "Managed threat signature and active threat defense StrictOrder group names, priorities and actions. DEFAULT preserves the group's actions."
  type        = map(object({ priority = number, action = string }))
  nullable    = false
  default = {
    AttackInfrastructureStrictOrder    = { priority = 20, action = "DEFAULT" }
    ThreatSignaturesMalwareStrictOrder = { priority = 30, action = "DEFAULT" }
  }
  validation {
    condition = try(
      contains(keys(var.firewall_managed_groups), "AttackInfrastructureStrictOrder") && length(var.firewall_managed_groups) >= 2 &&
      alltrue([for name, group in var.firewall_managed_groups :
        (name == "AttackInfrastructureStrictOrder" || can(regex("^ThreatSignatures[A-Za-z0-9]+StrictOrder$", name))) &&
        contains(["DEFAULT", "DROP_TO_ALERT"], group.action)
      ]), false
    )
    error_message = "Supply at least one StrictOrder threat signature and AttackInfrastructureStrictOrder, each with DEFAULT or DROP_TO_ALERT."
  }
}

variable "firewall_group_priorities" {
  description = "Strict evaluation priorities for the alert-only and business-allow rule groups."
  type        = object({ log_only = number, business = number })
  nullable    = false
  default     = { log_only = 10, business = 100 }
}

variable "firewall_atd_deep_threat_inspection" {
  description = "Explicitly allow or decline service log analysis for the active threat defense group."
  type        = bool
  nullable    = false
  default     = false
}

variable "firewall_business_rules" {
  description = "Additional allowed flows in evaluation order. Use any, a CIDR or @prefixList as an address, and any, a port or a closed start:end port range. A domain matches an exact HTTP Host or TLS SNI."
  type = list(object({
    protocol         = string
    source           = string
    source_port      = string
    direction        = string
    destination      = string
    destination_port = string
    domain           = optional(string)
  }))
  nullable = false
  default  = []

  validation {
    condition     = length(var.firewall_business_rules) < 1000
    error_message = "Supply at most 999 additional firewall rules."
  }

  validation {
    condition = alltrue([
      for rule in var.firewall_business_rules : try(
        contains(["ip", "tcp", "udp", "icmp", "icmpv6", "http", "tls"], rule.protocol) &&
        contains(["->", "<>"], rule.direction), false
      )
    ])
    error_message = "Use ip, tcp, udp, icmp, icmpv6, http or tls with direction -> or <>."
  }

  validation {
    condition = alltrue([for rule in var.firewall_business_rules : try(
      alltrue([for address in [rule.source, rule.destination] :
        address == "any" || can(cidrhost(address, 0)) || contains(local.firewall_prefix_references, address)
      ]), false
    )])
    error_message = "Use any, a CIDR or a configured @prefixList for each address."
  }

  validation {
    condition = try(alltrue([
      for rule in var.firewall_business_rules :
      contains(["http", "tls"], rule.protocol) && rule.direction == "->" if rule.domain != null
    ]), false)
    error_message = "Domains require an HTTP or TLS rule directed to a server."
  }

  validation {
    condition = try(alltrue([
      for domain in var.firewall_business_rules[*].domain :
      length(domain) <= 253 && alltrue([
        for label in split(".", domain) : can(regex("^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$", label))
      ]) if domain != null
    ]), false)
    error_message = "Supply a valid DNS name of up to 253 characters."
  }
}

variable "firewall_tls_inspection" {
  description = "TLS inspection defaults to outbound HTTPS from both spokes. Set scope sources to override their CIDRs."
  type = object({
    direction               = optional(string, "OUTBOUND")
    server_certificate_arns = optional(set(string), [])
    revocation = object({
      revoked = optional(string, "REJECT")
      unknown = optional(string, "DROP")
    })
    scopes = list(object({
      sources      = optional(set(string))
      destinations = optional(set(string), ["0.0.0.0/0"])
      source_ports = optional(set(object({ from = number, to = number })), [
        { from = 0, to = 65535 }
      ])
      destination_ports = optional(set(object({ from = number, to = number })), [
        { from = 443, to = 443 }
      ])
    }))
  })
  nullable = false
  default = {
    revocation = {}
    scopes     = [{}]
  }
  validation {
    condition = try(
      contains(["INBOUND", "OUTBOUND", "BOTH"], var.firewall_tls_inspection.direction) &&
      ((length(var.firewall_tls_inspection.server_certificate_arns) > 0) == (var.firewall_tls_inspection.direction != "OUTBOUND")) &&
      alltrue([for arn in var.firewall_tls_inspection.server_certificate_arns :
        can(regex("^arn:[a-z0-9-]+:acm:[a-z0-9-]+:[0-9]{12}:certificate/[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", arn))
      ]) &&
      (var.firewall_tls_inspection.revocation == null ? true : (
        var.firewall_tls_inspection.direction != "INBOUND" &&
        alltrue([for action in values(var.firewall_tls_inspection.revocation) : contains(["PASS", "DROP", "REJECT"], action)])
      )), false
    )
    error_message = "Supply ACM server certificates for INBOUND or BOTH and none for OUTBOUND. Outbound revocation actions must be PASS, DROP or REJECT."
  }
  validation {
    condition = length(var.firewall_tls_inspection.scopes) > 0 && alltrue([
      for scope in var.firewall_tls_inspection.scopes : try(
        (scope.sources == null ? true : length(scope.sources) > 0) && length(scope.destinations) > 0 &&
        alltrue([for cidr in setunion(coalesce(scope.sources, toset([])), scope.destinations) : can(cidrhost(cidr, 0))]) &&
        length(scope.source_ports) > 0 && length(scope.destination_ports) > 0 &&
        alltrue([for port in setunion(scope.source_ports, scope.destination_ports) :
          port.from >= 0 && port.from <= port.to && port.to <= 65535 &&
          port.from == floor(port.from) && port.to == floor(port.to)
        ]), false
      )
    ])
    error_message = "Provide at least one scope with explicit source and destination CIDRs and integer port ranges from 0 to 65535."
  }
}

# -----------------------------------------------------------------------------
# 로그 수집 및 보존
# -----------------------------------------------------------------------------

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

variable "firewall_tls_log_retention_days" {
  description = "CloudWatch retention in days for TLS inspection logs, or 0 to retain them indefinitely."
  type        = number
  nullable    = false
  default     = 30
  validation {
    condition     = contains(local.observation_retention_days, var.firewall_tls_log_retention_days)
    error_message = "Enter a retention period supported by CloudWatch Logs."
  }
}

variable "network_flow_logs" {
  description = "Flow log targets, log groups, retention and reader roles. Relative log group names use the project prefix."
  nullable    = false
  type = object({
    groups            = map(number)
    reader_role_names = set(string)
    tgw               = map(string)
    regional_nat      = object({ log_group = string, traffic_type = string })
    user              = map(object({ log_group = string, traffic_type = string }))
  })
  default = {
    groups            = { tgw = 30, nat = 30, spoke-a = 30, spoke-b = 30, egress = 30, shared-services = 30 }
    reader_role_names = []
    tgw               = { gateway = "tgw" }
    regional_nat      = { log_group = "nat", traffic_type = "ALL" }
    user = {
      "vpc.spoke_a"         = { log_group = "spoke-a", traffic_type = "ALL" }
      "vpc.spoke_b"         = { log_group = "spoke-b", traffic_type = "ALL" }
      "vpc.egress"          = { log_group = "egress", traffic_type = "ALL" }
      "vpc.shared_services" = { log_group = "shared-services", traffic_type = "ALL" }
    }
  }

  validation {
    condition = (
      length(var.network_flow_logs.tgw) > 0 && length(var.network_flow_logs.user) > 0 &&
      alltrue([for key in keys(var.network_flow_logs.tgw) : contains(keys(local.observation_tgw_ids), key)]) &&
      alltrue([for key in keys(var.network_flow_logs.user) : contains(keys(local.flow_user_ids), key)]) &&
      alltrue([for target in concat([var.network_flow_logs.regional_nat], values(var.network_flow_logs.user)) :
        contains(["ALL", "ACCEPT", "REJECT"], target.traffic_type)
      ])
    )
    error_message = "Choose at least one project TGW target and one project VPC, subnet or ENI key such as vpc.spoke_a. Select ALL, ACCEPT or REJECT for NAT and user targets."
  }

  validation {
    condition = (
      toset(keys(var.network_flow_logs.groups)) == toset(concat(
        values(var.network_flow_logs.tgw), [var.network_flow_logs.regional_nat.log_group],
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
    condition = alltrue([
      for name in keys(var.network_flow_logs.groups) :
      (startswith(name, "/") || length("${local.flow_log_group_prefix}${name}") <= 512) &&
      !contains(module.firewall.log_group_names, name)
    ])
    error_message = "Flow log group names must fit within 512 characters including the project prefix and must differ from firewall log group names."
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

# -----------------------------------------------------------------------------
# 경보·구성 기록·도달 가능성 분석
# -----------------------------------------------------------------------------

variable "network_alarm_policy" {
  description = "TGW and NAT alarm targets, thresholds and notifications. Empty NAT zones use the deployment AZ."
  nullable    = false
  type = object({
    tgw_targets         = optional(set(string), ["gateway"])
    nat_zones           = optional(set(string), [])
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
      alltrue([for zone in var.network_alarm_policy.nat_zones : can(regex("^[a-z]{2}(-[a-z]+)+-[0-9]+[a-z]$", zone))]) &&
      contains(["missing", "zero"], var.network_alarm_policy.zero_denominator) &&
      alltrue([for email in var.network_alarm_policy.email_subscriptions : can(regex("^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$", email))])
    )
    error_message = "Provide supported TGW targets, optional NAT zones, missing or zero for an empty denominator, and valid subscription email addresses."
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

variable "firewall_config" {
  description = "AWS Config role type, recorded firewall resource types and optional S3 bucket name. Terraform assigns a unique bucket name when omitted."
  type = object({
    role_type = optional(string, "service_linked")
    resource_types = optional(set(string), [
      "AWS::NetworkFirewall::Firewall",
      "AWS::NetworkFirewall::FirewallPolicy",
      "AWS::NetworkFirewall::RuleGroup",
      "AWS::NetworkFirewall::TLSInspectionConfiguration"
    ])
    bucket_name = optional(string)
  })
  default  = {}
  nullable = false

  validation {
    condition = (
      contains(["customer", "service_linked"], var.firewall_config.role_type) &&
      contains(var.firewall_config.resource_types, "AWS::NetworkFirewall::Firewall")
    )
    error_message = "Choose a customer or service_linked role and include AWS::NetworkFirewall::Firewall in the recorder scope."
  }

  validation {
    condition = var.firewall_config.bucket_name == null ? true : (
      can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.firewall_config.bucket_name)) &&
      !strcontains(var.firewall_config.bucket_name, "..") && !can(cidrhost("${var.firewall_config.bucket_name}/32", 0))
    )
    error_message = "Supply a globally unique S3 bucket name with 3–63 valid characters, or omit it for an automatic name."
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
    spoke_a_ssm         = { source = "instance.spoke_a", destination = "endpoint.ssm", protocol = "tcp", destination_port = 443, expected_reachable = true }
    spoke_a_ssmmessages = { source = "instance.spoke_a", destination = "endpoint.ssmmessages", protocol = "tcp", destination_port = 443, expected_reachable = true }
    spoke_a_ec2messages = { source = "instance.spoke_a", destination = "endpoint.ec2messages", protocol = "tcp", destination_port = 443, expected_reachable = true }
    spoke_b_ssm         = { source = "instance.spoke_b", destination = "endpoint.ssm", protocol = "tcp", destination_port = 443, expected_reachable = true }
    spoke_b_ssmmessages = { source = "instance.spoke_b", destination = "endpoint.ssmmessages", protocol = "tcp", destination_port = 443, expected_reachable = true }
    spoke_b_ec2messages = { source = "instance.spoke_b", destination = "endpoint.ec2messages", protocol = "tcp", destination_port = 443, expected_reachable = true }
    spoke_a_to_spoke_b  = { source = "instance.spoke_a", destination = "instance.spoke_b", protocol = "tcp", destination_port = 443, expected_reachable = false }
    spoke_b_to_spoke_a  = { source = "instance.spoke_b", destination = "instance.spoke_a", protocol = "tcp", destination_port = 443, expected_reachable = false }
  }

  validation {
    condition = length(var.network_analysis_paths) > 0 && alltrue([for path in var.network_analysis_paths :
      contains(["tcp", "udp"], path.protocol) && path.expected_reachable != null &&
      (path.destination_port == null ? true : path.destination_port >= 0 && path.destination_port <= 65535 && floor(path.destination_port) == path.destination_port) &&
      length(setsubtract([path.source, path.destination], keys(local.analysis_endpoints))) == 0
    ])
    error_message = "Supply at least one path between project endpoint keys such as instance.spoke_a and endpoint.ssm. Set tcp or udp, expected reachability and an optional integer port from 0 to 65535."
  }
}
