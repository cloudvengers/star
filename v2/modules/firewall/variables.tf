# -----------------------------------------------------------------------------
# 방화벽 배치 및 네트워크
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

variable "availability_zone_id" {
  description = "Availability Zone ID for the firewall."
  type        = string
  nullable    = false
}

variable "transit_gateway_id" {
  description = "Transit Gateway ID after the egress VPC attachment is ready."
  type        = string
  nullable    = false
}

variable "endpoint_eni_ids" {
  description = "SSM endpoint network interface IDs by service."
  type        = map(string)
  nullable    = false
}

variable "spoke_cidrs" {
  description = "Spoke IPv4 CIDRs in firewall rule order."
  type        = list(string)
  nullable    = false
}

# -----------------------------------------------------------------------------
# 트래픽 규칙 및 TLS 검사
# -----------------------------------------------------------------------------

variable "home_net_cidrs" {
  description = "HOME_NET CIDR blocks for firewall policy"
  type        = list(string)
  nullable    = false
}

variable "firewall_prefix_lists" {
  description = "Customer-managed IP sets keyed by the name used in firewall rules."
  type = map(object({
    address_family = string
    max_entries    = number
    cidrs          = set(string)
  }))
  nullable = false
}

variable "firewall_alert_rules_file" {
  description = "Path to the alert rules template. The template receives alert_source."
  type        = string
  default     = null
}

variable "firewall_alert_source" {
  description = "Source for country and domain alerts. Use $HOME_NET or @prefixList."
  type        = string
  nullable    = false
}

variable "firewall_managed_groups" {
  description = "Managed threat signature and active threat defense StrictOrder group names, priorities and actions. DEFAULT preserves the group's actions."
  type        = map(object({ priority = number, action = string }))
  nullable    = false
}

variable "firewall_group_priorities" {
  description = "Strict evaluation priorities for the alert-only and business-allow rule groups."
  type        = object({ log_only = number, business = number })
  nullable    = false
}

variable "firewall_atd_deep_threat_inspection" {
  description = "Explicitly allow or decline service log analysis for the active threat defense group."
  type        = bool
  nullable    = false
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
}

variable "firewall_tls_inspection" {
  description = "Inbound/outbound certificate ARNs, explicit TCP scopes and outbound certificate revocation policy. Use null for revocation when disabled and for the CA on inbound-only inspection."
  type = object({
    direction                 = string
    certificate_authority_arn = string
    server_certificate_arns   = set(string)
    revocation                = object({ revoked = string, unknown = string })
    scopes = list(object({
      sources           = set(string)
      destinations      = set(string)
      source_ports      = set(object({ from = number, to = number }))
      destination_ports = set(object({ from = number, to = number }))
    }))
  })
  nullable = false
}

# -----------------------------------------------------------------------------
# 로그 암호화 및 보존
# -----------------------------------------------------------------------------

variable "logs_kms_key_arn" {
  description = "Customer-managed KMS key for the project's firewall logs."
  type        = string
  default     = null
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days"
  type        = number
  nullable    = false
}

variable "firewall_tls_log_retention_days" {
  description = "CloudWatch retention in days for TLS inspection logs, or 0 to retain them indefinitely."
  type        = number
  nullable    = false
}
