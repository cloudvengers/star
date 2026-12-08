mock_provider "aws" {}

run "zonal_nat" {
  command = plan

  module {
    source = "./modules/egress_vpc"
  }

  variables {
    project_name      = "network-test"
    availability_zone = "us-east-1a"
    egress_vpc_cidr   = "100.64.0.0/16"
  }

  override_resource {
    target          = aws_subnet.public
    override_during = plan
    values          = { id = "subnet-00000000000000001" }
  }

  override_resource {
    target          = aws_eip.nat
    override_during = plan
    values          = { id = "eipalloc-00000000000000001" }
  }

  override_resource {
    target          = aws_nat_gateway.main
    override_during = plan
    values          = { id = "nat-00000000000000001", network_interface_id = "eni-00000000000000001" }
  }

  override_resource {
    target          = aws_internet_gateway.main
    override_during = plan
    values          = { id = "igw-00000000000000001" }
  }

  override_resource {
    target          = aws_route_table.public
    override_during = plan
    values          = { id = "rtb-00000000000000001" }
  }

  override_resource {
    target          = aws_route_table.tgw
    override_during = plan
    values          = { id = "rtb-00000000000000002" }
  }

  assert {
    condition = (
      aws_nat_gateway.main.allocation_id == aws_eip.nat.id && aws_eip.nat.domain == "vpc" &&
      aws_nat_gateway.main.subnet_id == aws_subnet.public.id && aws_subnet.public.map_public_ip_on_launch &&
      aws_subnet.public.availability_zone == var.availability_zone &&
      aws_route_table_association.public.subnet_id == aws_subnet.public.id && aws_route_table_association.public.route_table_id == output.public_route_table_id &&
      output.nat_eni_id == "eni-00000000000000001" && output.nat_gateway_id == "nat-00000000000000001"
    )
    error_message = "The NAT must use the explicit VPC EIP and the public subnet in the selected AZ. Its exported interface must identify the zonal NAT."
  }

  assert {
    condition = (
      aws_route.tgw_default.destination_cidr_block == "0.0.0.0/0" && aws_route.tgw_default.route_table_id == aws_route_table.tgw.id &&
      aws_route.tgw_default.nat_gateway_id == output.nat_gateway_id && aws_route.public_default.destination_cidr_block == "0.0.0.0/0" &&
      aws_route.public_default.route_table_id == aws_route_table.public.id && aws_route.public_default.gateway_id == aws_internet_gateway.main.id
    )
    error_message = "The attachment subnet must send its default route to the NAT. The public subnet must send its default route to the internet gateway."
  }
}

run "inspected_return_routes" {
  command = plan

  module {
    source = "./modules/routing"
  }

  variables {
    public_route_table_id    = "rtb-00000000000000001"
    workload_route_table_ids = { spoke_a = "rtb-00000000000000002", spoke_b = "rtb-00000000000000003" }
    spoke_cidrs              = { spoke_a = "172.20.0.0/16", spoke_b = "192.168.0.0/16" }
    attached_gateway_ids     = { spoke_a = "tgw-00000000000000001", spoke_b = "tgw-00000000000000001", egress = "tgw-00000000000000001" }
    attachment_ids           = { spoke_a = "tgw-attach-00000000000000001", spoke_b = "tgw-attach-00000000000000002", egress = "tgw-attach-00000000000000003" }
    route_table_ids          = { spoke = "tgw-rtb-00000000000000001", egress = "tgw-rtb-00000000000000002", inspection = "tgw-rtb-00000000000000003" }
    firewall_attachment_id   = "tgw-attach-00000000000000004"
  }

  assert {
    condition = (
      toset(keys(aws_route.egress_public_to_spoke)) == toset(keys(var.spoke_cidrs)) &&
      alltrue([for key, route in aws_route.egress_public_to_spoke :
        route.destination_cidr_block == var.spoke_cidrs[key] && route.route_table_id == var.public_route_table_id && route.transit_gateway_id == var.attached_gateway_ids.egress
      ]) && toset(keys(aws_route.spoke_default)) == toset(keys(var.spoke_cidrs)) &&
      alltrue([for key, route in aws_route.spoke_default :
        route.destination_cidr_block == "0.0.0.0/0" && route.route_table_id == var.workload_route_table_ids[key] && route.transit_gateway_id == var.attached_gateway_ids[key]
      ])
    )
    error_message = "Both workload subnets must forward to the TGW. The NAT public route table must return through the TGW to each configured spoke CIDR."
  }

  assert {
    condition = (
      aws_ec2_transit_gateway_route.spoke_to_inspection.transit_gateway_attachment_id == var.firewall_attachment_id &&
      aws_ec2_transit_gateway_route.spoke_to_inspection.transit_gateway_route_table_id == var.route_table_ids.spoke &&
      aws_ec2_transit_gateway_route.egress_to_inspection.transit_gateway_attachment_id == var.firewall_attachment_id &&
      aws_ec2_transit_gateway_route.egress_to_inspection.transit_gateway_route_table_id == var.route_table_ids.egress &&
      aws_ec2_transit_gateway_route.inspection_to_egress.transit_gateway_attachment_id == var.attachment_ids.egress &&
      aws_ec2_transit_gateway_route.inspection_to_egress.transit_gateway_route_table_id == var.route_table_ids.inspection &&
      alltrue([for route in [aws_ec2_transit_gateway_route.spoke_to_inspection, aws_ec2_transit_gateway_route.egress_to_inspection, aws_ec2_transit_gateway_route.inspection_to_egress] :
        route.destination_cidr_block == "0.0.0.0/0"
      ]) &&
      aws_ec2_transit_gateway_route_table_propagation.spoke_a_to_inspection.transit_gateway_attachment_id == var.attachment_ids.spoke_a &&
      aws_ec2_transit_gateway_route_table_propagation.spoke_b_to_inspection.transit_gateway_attachment_id == var.attachment_ids.spoke_b &&
      alltrue([for propagation in [aws_ec2_transit_gateway_route_table_propagation.spoke_a_to_inspection, aws_ec2_transit_gateway_route_table_propagation.spoke_b_to_inspection] :
        propagation.transit_gateway_route_table_id == var.route_table_ids.inspection
      ])
    )
    error_message = "Both directions must traverse the firewall. The inspection table must learn both spoke routes and use the egress attachment as its default."
  }
}

run "spoke_instance_and_endpoints" {
  command = plan

  module {
    source = "./modules/spoke"
  }

  variables {
    ami_id            = "ami-0123456789abcdef0"
    availability_zone = "us-west-2b"
    aws_region        = "us-west-2"
    egress_vpc_cidr   = "100.64.0.0/16"
    instance_type     = "t3.micro"
    project_name      = "spoke-test"
    spoke_name        = "spoke-b"
    vpc_cidr          = "172.20.0.0/16"
  }

  override_resource {
    target          = aws_vpc.main
    override_during = plan
    values          = { id = "vpc-00000000000000001" }
  }

  override_resource {
    target          = aws_subnet.workload
    override_during = plan
    values          = { id = "subnet-00000000000000001" }
  }

  override_resource {
    target          = aws_security_group.endpoints
    override_during = plan
    values          = { id = "sg-00000000000000001" }
  }

  override_resource {
    target          = aws_security_group.main
    override_during = plan
    values          = { id = "sg-00000000000000002" }
  }

  override_resource {
    target          = aws_vpc_endpoint.ssm["ssm"]
    override_during = plan
    values          = { id = "vpce-00000000000000001", network_interface_ids = ["eni-00000000000000001"] }
  }

  override_resource {
    target          = aws_vpc_endpoint.ssm["ssmmessages"]
    override_during = plan
    values          = { id = "vpce-00000000000000002", network_interface_ids = ["eni-00000000000000002"] }
  }

  assert {
    condition = (
      aws_instance.main.ami == var.ami_id && aws_instance.main.instance_type == var.instance_type &&
      aws_instance.main.metadata_options[0].http_tokens == "required" && one(aws_instance.main.root_block_device).encrypted &&
      aws_instance.main.iam_instance_profile == aws_iam_instance_profile.main.name &&
      aws_iam_role_policy_attachment.ssm.role == aws_iam_instance_profile.main.role &&
      aws_iam_role_policy_attachment.ssm.policy_arn == "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore" &&
      aws_instance.main.subnet_id == aws_subnet.workload.id
    )
    error_message = "The spoke instance must use the selected AMI and type, IMDSv2, encrypted storage, the workload subnet and the SSM role."
  }

  assert {
    condition = (
      aws_vpc.main.enable_dns_support && aws_vpc.main.enable_dns_hostnames &&
      toset(keys(aws_vpc_endpoint.ssm)) == toset(["ssm", "ssmmessages"]) &&
      alltrue([for service, endpoint in aws_vpc_endpoint.ssm :
        endpoint.vpc_id == aws_vpc.main.id && endpoint.subnet_ids == toset([aws_subnet.workload.id]) &&
        endpoint.security_group_ids == toset([aws_security_group.endpoints.id]) && endpoint.private_dns_enabled &&
        endpoint.vpc_endpoint_type == "Interface" && endpoint.service_name == "com.amazonaws.${var.aws_region}.${service}"
      ]) &&
      output.endpoint_ids == { ssm = "vpce-00000000000000001", ssmmessages = "vpce-00000000000000002" } &&
      output.endpoint_eni_ids == { ssm = "eni-00000000000000001", ssmmessages = "eni-00000000000000002" }
    )
    error_message = "Both SSM interface endpoints must use private DNS, the local workload subnet and endpoint security group, and export the matching IDs."
  }

  assert {
    condition = (
      aws_security_group.endpoints.vpc_id == aws_vpc.main.id && aws_instance.main.vpc_security_group_ids == toset([aws_security_group.main.id]) &&
      one(aws_security_group.endpoints.ingress).protocol == "tcp" && one(aws_security_group.endpoints.ingress).from_port == 443 &&
      one(aws_security_group.endpoints.ingress).to_port == 443 && one(aws_security_group.endpoints.ingress).cidr_blocks == tolist([var.vpc_cidr]) &&
      toset([for rule in aws_security_group.main.ingress : rule.protocol]) == toset(["icmp"])
    )
    error_message = "Endpoint ingress must allow HTTPS only from this spoke CIDR. Instance ingress must admit only ICMP, excluding TCP 443 between spokes."
  }
}
