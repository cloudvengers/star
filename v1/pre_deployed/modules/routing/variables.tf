variable "attached_gateway_ids" {
  description = "Transit Gateway ID from each VPC attachment, keyed by VPC."
  type        = map(string)
  nullable    = false
}

variable "attachment_ids" {
  description = "Transit Gateway VPC attachment IDs by VPC key."
  type        = map(string)
  nullable    = false
}

variable "firewall_attachment_id" {
  description = "Transit Gateway firewall attachment ID."
  type        = string
  nullable    = false
}

variable "public_route_table_id" {
  description = "Route table ID for the public NAT subnet."
  type        = string
  nullable    = false
}

variable "route_table_ids" {
  description = "Transit Gateway route table IDs by purpose."
  type        = map(string)
  nullable    = false
}

variable "spoke_cidrs" {
  description = "Spoke IPv4 CIDRs by spoke key."
  type        = map(string)
  nullable    = false
}

variable "workload_route_table_ids" {
  description = "Workload route table IDs by spoke key."
  type        = map(string)
  nullable    = false

  validation {
    condition     = keys(var.workload_route_table_ids) == keys(var.spoke_cidrs)
    error_message = "workload_route_table_ids and spoke_cidrs must use the same spoke keys."
  }
}
