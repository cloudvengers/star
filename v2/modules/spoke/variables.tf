# -----------------------------------------------------------------------------
# Spoke VPC 및 서브넷
# -----------------------------------------------------------------------------

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  nullable    = false
}

variable "spoke_name" {
  description = "Spoke name used in AWS resource names and tags."
  type        = string
  nullable    = false
}

variable "availability_zone" {
  description = "Availability Zone for deployment"
  type        = string
  nullable    = false
}

variable "vpc_cidr" {
  description = "IPv4 CIDR for this spoke VPC."
  type        = string
  nullable    = false
}

variable "egress_vpc_cidr" {
  description = "CIDR block for Egress VPC"
  type        = string
  nullable    = false
}

# -----------------------------------------------------------------------------
# EC2 워크로드
# -----------------------------------------------------------------------------

variable "spoke_icmp_source_cidr" {
  description = "IPv4 source CIDR for the spoke ICMP ingress rule."
  type        = string
  default     = "10.0.0.0/8"
  nullable    = false

  validation {
    condition     = can(cidrnetmask(var.spoke_icmp_source_cidr))
    error_message = "Supply a valid IPv4 CIDR for the spoke ICMP source."
  }
}

variable "ami_id" {
  description = "Regional Amazon Linux AMI ID."
  type        = string
  nullable    = false
}

variable "instance_type" {
  description = "EC2 instance type compatible with the x86_64 Amazon Linux 2023 AMI in the selected AZ"
  type        = string
  nullable    = false
}

variable "firewall_ca_certificate_pem" {
  description = "Public TLS inspection CA certificate to trust in Amazon Linux."
  type        = string
  nullable    = false
}
