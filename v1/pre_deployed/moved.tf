moved {
  from = aws_cloudwatch_log_group.firewall_alert
  to   = module.firewall.aws_cloudwatch_log_group.firewall_alert
}

moved {
  from = aws_cloudwatch_log_group.firewall_flow
  to   = module.firewall.aws_cloudwatch_log_group.firewall_flow
}

moved {
  from = aws_ec2_transit_gateway.main
  to   = module.transit_gateway.aws_ec2_transit_gateway.main
}

moved {
  from = aws_ec2_transit_gateway_route.egress_to_inspection
  to   = module.routing.aws_ec2_transit_gateway_route.egress_to_inspection
}

moved {
  from = aws_ec2_transit_gateway_route.inspection_to_egress
  to   = module.routing.aws_ec2_transit_gateway_route.inspection_to_egress
}

moved {
  from = aws_ec2_transit_gateway_route.spoke_to_inspection
  to   = module.routing.aws_ec2_transit_gateway_route.spoke_to_inspection
}

moved {
  from = aws_ec2_transit_gateway_route_table.egress
  to   = module.transit_gateway.aws_ec2_transit_gateway_route_table.egress
}

moved {
  from = aws_ec2_transit_gateway_route_table.inspection
  to   = module.transit_gateway.aws_ec2_transit_gateway_route_table.inspection
}

moved {
  from = aws_ec2_transit_gateway_route_table.spoke
  to   = module.transit_gateway.aws_ec2_transit_gateway_route_table.spoke
}

moved {
  from = aws_ec2_transit_gateway_route_table_association.egress
  to   = module.routing.aws_ec2_transit_gateway_route_table_association.egress
}

moved {
  from = aws_ec2_transit_gateway_route_table_association.inspection
  to   = module.routing.aws_ec2_transit_gateway_route_table_association.inspection
}

moved {
  from = aws_ec2_transit_gateway_route_table_association.spoke_a
  to   = module.routing.aws_ec2_transit_gateway_route_table_association.spoke_a
}

moved {
  from = aws_ec2_transit_gateway_route_table_association.spoke_b
  to   = module.routing.aws_ec2_transit_gateway_route_table_association.spoke_b
}

moved {
  from = aws_ec2_transit_gateway_route_table_propagation.spoke_a_to_inspection
  to   = module.routing.aws_ec2_transit_gateway_route_table_propagation.spoke_a_to_inspection
}

moved {
  from = aws_ec2_transit_gateway_route_table_propagation.spoke_b_to_inspection
  to   = module.routing.aws_ec2_transit_gateway_route_table_propagation.spoke_b_to_inspection
}

moved {
  from = aws_ec2_transit_gateway_vpc_attachment.egress
  to   = module.transit_gateway.aws_ec2_transit_gateway_vpc_attachment.main["egress"]
}

moved {
  from = aws_ec2_transit_gateway_vpc_attachment.spoke_a
  to   = module.transit_gateway.aws_ec2_transit_gateway_vpc_attachment.main["spoke_a"]
}

moved {
  from = aws_ec2_transit_gateway_vpc_attachment.spoke_b
  to   = module.transit_gateway.aws_ec2_transit_gateway_vpc_attachment.main["spoke_b"]
}

moved {
  from = aws_eip.egress_nat
  to   = module.egress_vpc.aws_eip.nat
}

moved {
  from = aws_iam_instance_profile.spoke_a
  to   = module.spoke["spoke_a"].aws_iam_instance_profile.main
}

moved {
  from = aws_iam_instance_profile.spoke_b
  to   = module.spoke["spoke_b"].aws_iam_instance_profile.main
}

moved {
  from = aws_iam_role.spoke_a_instance
  to   = module.spoke["spoke_a"].aws_iam_role.main
}

moved {
  from = aws_iam_role.spoke_b_instance
  to   = module.spoke["spoke_b"].aws_iam_role.main
}

moved {
  from = aws_iam_role_policy_attachment.spoke_a_ssm
  to   = module.spoke["spoke_a"].aws_iam_role_policy_attachment.ssm
}

moved {
  from = aws_iam_role_policy_attachment.spoke_b_ssm
  to   = module.spoke["spoke_b"].aws_iam_role_policy_attachment.ssm
}

moved {
  from = aws_instance.spoke_a
  to   = module.spoke["spoke_a"].aws_instance.main
}

moved {
  from = aws_instance.spoke_b
  to   = module.spoke["spoke_b"].aws_instance.main
}

moved {
  from = aws_internet_gateway.egress
  to   = module.egress_vpc.aws_internet_gateway.main
}

moved {
  from = aws_nat_gateway.egress
  to   = module.egress_vpc.aws_nat_gateway.main
}

moved {
  from = aws_networkfirewall_firewall.main
  to   = module.firewall.aws_networkfirewall_firewall.main
}

moved {
  from = aws_networkfirewall_firewall_policy.main
  to   = module.firewall.aws_networkfirewall_firewall_policy.main
}

moved {
  from = aws_networkfirewall_logging_configuration.main
  to   = module.firewall.aws_networkfirewall_logging_configuration.main
}

moved {
  from = aws_networkfirewall_rule_group.egress_allow_list
  to   = module.firewall.aws_networkfirewall_rule_group.egress_allow_list
}

moved {
  from = aws_networkfirewall_rule_group.log_only
  to   = module.firewall.aws_networkfirewall_rule_group.log_only
}

moved {
  from = aws_route.egress_public_default
  to   = module.egress_vpc.aws_route.public_default
}

moved {
  from = aws_route.egress_public_to_spoke["spoke_a"]
  to   = module.routing.aws_route.egress_public_to_spoke["spoke_a"]
}

moved {
  from = aws_route.egress_public_to_spoke["spoke_b"]
  to   = module.routing.aws_route.egress_public_to_spoke["spoke_b"]
}

moved {
  from = aws_route.egress_tgw_default
  to   = module.egress_vpc.aws_route.tgw_default
}

moved {
  from = aws_route.spoke_a_workload_default
  to   = module.routing.aws_route.spoke_default["spoke_a"]
}

moved {
  from = aws_route.spoke_b_workload_default
  to   = module.routing.aws_route.spoke_default["spoke_b"]
}

moved {
  from = aws_route_table.egress_public
  to   = module.egress_vpc.aws_route_table.public
}

moved {
  from = aws_route_table.egress_tgw
  to   = module.egress_vpc.aws_route_table.tgw
}

moved {
  from = aws_route_table.spoke_a_tgw
  to   = module.spoke["spoke_a"].aws_route_table.tgw
}

moved {
  from = aws_route_table.spoke_a_workload
  to   = module.spoke["spoke_a"].aws_route_table.workload
}

moved {
  from = aws_route_table.spoke_b_tgw
  to   = module.spoke["spoke_b"].aws_route_table.tgw
}

moved {
  from = aws_route_table.spoke_b_workload
  to   = module.spoke["spoke_b"].aws_route_table.workload
}

moved {
  from = aws_route_table_association.egress_public
  to   = module.egress_vpc.aws_route_table_association.public
}

moved {
  from = aws_route_table_association.egress_tgw
  to   = module.egress_vpc.aws_route_table_association.tgw
}

moved {
  from = aws_route_table_association.spoke_a_tgw
  to   = module.spoke["spoke_a"].aws_route_table_association.tgw
}

moved {
  from = aws_route_table_association.spoke_a_workload
  to   = module.spoke["spoke_a"].aws_route_table_association.workload
}

moved {
  from = aws_route_table_association.spoke_b_tgw
  to   = module.spoke["spoke_b"].aws_route_table_association.tgw
}

moved {
  from = aws_route_table_association.spoke_b_workload
  to   = module.spoke["spoke_b"].aws_route_table_association.workload
}

moved {
  from = aws_security_group.spoke_a_endpoints
  to   = module.spoke["spoke_a"].aws_security_group.endpoints
}

moved {
  from = aws_security_group.spoke_a_instance
  to   = module.spoke["spoke_a"].aws_security_group.main
}

moved {
  from = aws_security_group.spoke_b_endpoints
  to   = module.spoke["spoke_b"].aws_security_group.endpoints
}

moved {
  from = aws_security_group.spoke_b_instance
  to   = module.spoke["spoke_b"].aws_security_group.main
}

moved {
  from = aws_subnet.egress_public
  to   = module.egress_vpc.aws_subnet.public
}

moved {
  from = aws_subnet.egress_tgw
  to   = module.egress_vpc.aws_subnet.tgw
}

moved {
  from = aws_subnet.spoke_a_tgw
  to   = module.spoke["spoke_a"].aws_subnet.tgw
}

moved {
  from = aws_subnet.spoke_a_workload
  to   = module.spoke["spoke_a"].aws_subnet.workload
}

moved {
  from = aws_subnet.spoke_b_tgw
  to   = module.spoke["spoke_b"].aws_subnet.tgw
}

moved {
  from = aws_subnet.spoke_b_workload
  to   = module.spoke["spoke_b"].aws_subnet.workload
}

moved {
  from = aws_vpc.egress
  to   = module.egress_vpc.aws_vpc.main
}

moved {
  from = aws_vpc.spoke_a
  to   = module.spoke["spoke_a"].aws_vpc.main
}

moved {
  from = aws_vpc.spoke_b
  to   = module.spoke["spoke_b"].aws_vpc.main
}

moved {
  from = aws_vpc_endpoint.spoke_a_ssm
  to   = module.spoke["spoke_a"].aws_vpc_endpoint.ssm["ssm"]
}

moved {
  from = aws_vpc_endpoint.spoke_a_ssmmessages
  to   = module.spoke["spoke_a"].aws_vpc_endpoint.ssm["ssmmessages"]
}

moved {
  from = aws_vpc_endpoint.spoke_b_ssm
  to   = module.spoke["spoke_b"].aws_vpc_endpoint.ssm["ssm"]
}

moved {
  from = aws_vpc_endpoint.spoke_b_ssmmessages
  to   = module.spoke["spoke_b"].aws_vpc_endpoint.ssm["ssmmessages"]
}
