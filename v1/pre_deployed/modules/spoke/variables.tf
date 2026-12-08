variable "ami_id" {
  description = "Regional Amazon Linux AMI ID."
  type        = string
  nullable    = false
}

variable "availability_zone" {
  description = "Availability Zone for deployment"
  type        = string
  nullable    = false
}

variable "aws_region" {
  description = "AWS Region for the Systems Manager endpoint services."
  type        = string
  nullable    = false
}

variable "egress_vpc_cidr" {
  description = "CIDR block for Egress VPC"
  type        = string
  nullable    = false
}

variable "instance_type" {
  description = "EC2 instance type compatible with the x86_64 Amazon Linux 2023 AMI in the selected AZ"
  type        = string
  nullable    = false
}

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

variable "vpc_cidr" {
  description = "IPv4 CIDR for this spoke VPC."
  type        = string
  nullable    = false
}
