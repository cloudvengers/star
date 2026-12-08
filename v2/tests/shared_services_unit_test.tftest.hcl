mock_provider "aws" {}

run "central_ssm" {
  command = plan

  module {
    source = "./modules/shared_services"
  }

  variables {
    availability_zone = "us-east-1a"
    vpc_cidr          = "172.25.0.0/16"
    project_name      = "network-test"
    aws_region        = "us-east-1"
    spoke_cidrs       = { spoke_a = "172.20.0.0/16", spoke_b = "192.168.0.0/16" }
    spoke_vpc_ids     = { spoke_a = "vpc-0000000000000000a", spoke_b = "vpc-0000000000000000b" }
  }

  override_resource {
    target          = aws_vpc.main
    override_during = plan
    values          = { id = "vpc-0000000000000000c" }
  }

  override_resource {
    target          = aws_subnet.tgw
    override_during = plan
    values          = { id = "subnet-00000000000000001" }
  }

  override_resource {
    target          = aws_subnet.endpoint
    override_during = plan
    values          = { id = "subnet-00000000000000002" }
  }

  override_resource {
    target          = aws_route_table.endpoint
    override_during = plan
    values          = { id = "rtb-00000000000000003" }
  }

  override_resource {
    target          = aws_security_group.endpoint
    override_during = plan
    values          = { id = "sg-00000000000000001" }
  }

  override_resource {
    target          = aws_route53profiles_profile.ssm
    override_during = plan
    values          = { id = "rp-0123456789abcdef0" }
  }

  override_resource {
    target          = aws_vpc_endpoint.ssm["ssm"]
    override_during = plan
    values          = { arn = "arn:aws:ec2:us-east-1:123456789012:vpc-endpoint/vpce-00000000000000001" }
  }

  override_resource {
    target          = aws_vpc_endpoint.ssm["ssmmessages"]
    override_during = plan
    values          = { arn = "arn:aws:ec2:us-east-1:123456789012:vpc-endpoint/vpce-00000000000000002" }
  }

  override_resource {
    target          = aws_vpc_endpoint.ssm["ec2messages"]
    override_during = plan
    values          = { arn = "arn:aws:ec2:us-east-1:123456789012:vpc-endpoint/vpce-00000000000000003" }
  }

  assert {
    condition = (
      aws_vpc.main.cidr_block == var.vpc_cidr &&
      aws_vpc.main.enable_dns_support && aws_vpc.main.enable_dns_hostnames &&
      alltrue([for subnet in [aws_subnet.endpoint, aws_subnet.tgw] :
        subnet.vpc_id == aws_vpc.main.id && subnet.availability_zone == var.availability_zone
      ]) &&
      aws_subnet.tgw.cidr_block == "172.25.0.0/28" &&
      aws_subnet.endpoint.cidr_block == "172.25.1.0/24"
    )
    error_message = "Both subnets must use the shared services CIDR and the selected AZ."
  }

  assert {
    condition = (
      toset(keys(aws_vpc_endpoint.ssm)) == toset(["ssm", "ssmmessages", "ec2messages"]) &&
      toset(keys(aws_route53profiles_resource_association.ssm)) == toset(keys(aws_vpc_endpoint.ssm)) &&
      alltrue([for service, endpoint in aws_vpc_endpoint.ssm :
        endpoint.service_name == "com.amazonaws.${var.aws_region}.${service}" &&
        endpoint.vpc_endpoint_type == "Interface" && endpoint.private_dns_enabled &&
        endpoint.vpc_id == aws_vpc.main.id &&
        endpoint.subnet_ids == toset([aws_subnet.endpoint.id]) &&
        endpoint.security_group_ids == toset([aws_security_group.endpoint.id]) &&
        aws_route53profiles_resource_association.ssm[service].resource_arn == endpoint.arn &&
        aws_route53profiles_resource_association.ssm[service].profile_id == aws_route53profiles_profile.ssm.id
      ]) &&
      toset([for association in aws_route53profiles_association.spoke : association.resource_id]) == toset(values(var.spoke_vpc_ids)) &&
      alltrue([for association in aws_route53profiles_association.spoke : association.profile_id == aws_route53profiles_profile.ssm.id])
    )
    error_message = "All three private endpoints and both spoke VPCs must share the same Route 53 Profile."
  }

  assert {
    condition = (
      aws_security_group.endpoint.vpc_id == aws_vpc.main.id &&
      toset([for rule in aws_vpc_security_group_ingress_rule.https : rule.cidr_ipv4]) == toset(values(var.spoke_cidrs)) &&
      alltrue([for rule in aws_vpc_security_group_ingress_rule.https :
        rule.security_group_id == aws_security_group.endpoint.id &&
        rule.ip_protocol == "tcp" && rule.from_port == 443 && rule.to_port == 443
      ])
    )
    error_message = "The endpoint security group must allow HTTPS from both configured spoke CIDRs."
  }

  assert {
    condition = (
      aws_route_table_association.endpoint.subnet_id == aws_subnet.endpoint.id &&
      aws_route_table_association.endpoint.route_table_id == aws_route_table.endpoint.id
    )
    error_message = "The endpoint subnet must use its configured route table."
  }
}
