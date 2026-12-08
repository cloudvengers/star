variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  nullable    = false
}

variable "vpc_attachments" {
  description = "VPC and subnet IDs by attachment name."
  type        = map(object({ vpc_id = string, subnet_id = string }))
  nullable    = false
}
