variable "availability_zone" {
  description = "Availability Zone for deployment"
  type        = string
  nullable    = false
}

variable "egress_vpc_cidr" {
  description = "CIDR block for Egress VPC"
  type        = string
  nullable    = false
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  nullable    = false
}
