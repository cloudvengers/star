mock_provider "aws" {}

variables {
  spoke_cidrs              = { spoke_a = "172.20.0.0/16", spoke_b = "192.168.0.0/16" }
  endpoint_route_table_id  = "rtb-00000000000000003"
  nat_route_table_id       = "rtb-00000000000000002"
  workload_route_table_ids = { spoke_a = "rtb-00000000000000004", spoke_b = "rtb-00000000000000005" }
  transit_gateway_id       = "tgw-00000000000000001"
  firewall_attachment_id   = "tgw-attach-00000000000000005"
  attachment_ids           = { spoke_a = "tgw-attach-00000000000000001", spoke_b = "tgw-attach-00000000000000002", egress = "tgw-attach-00000000000000003", shared_services = "tgw-attach-00000000000000004" }
  route_table_ids          = { spoke = "tgw-rtb-00000000000000001", inspection = "tgw-rtb-00000000000000002", egress = "tgw-rtb-00000000000000003" }
}

run "nat_return_routes_to_both_spokes" {
  command = plan

  module {
    source = "./modules/routing"
  }

  assert {
    condition = (
      toset([for route in aws_route.egress_nat_to_spoke : route.destination_cidr_block]) == toset(values(var.spoke_cidrs)) &&
      alltrue([for route in aws_route.egress_nat_to_spoke :
        route.route_table_id == var.nat_route_table_id &&
        route.transit_gateway_id == var.transit_gateway_id
      ])
    )
    error_message = "The regional NAT route table must send each configured spoke CIDR back to the transit gateway."
  }

  assert {
    condition = alltrue([for key in ["spoke_a", "spoke_b", "shared_services"] :
      aws_ec2_transit_gateway_route_table_association.spoke_table[key].transit_gateway_attachment_id == var.attachment_ids[key] &&
      aws_ec2_transit_gateway_route_table_association.spoke_table[key].transit_gateway_route_table_id == var.route_table_ids.spoke &&
      aws_ec2_transit_gateway_route_table_propagation.to_inspection[key].transit_gateway_attachment_id == var.attachment_ids[key] &&
      aws_ec2_transit_gateway_route_table_propagation.to_inspection[key].transit_gateway_route_table_id == var.route_table_ids.inspection
    ])
    error_message = "Spokes and shared services must use the spoke table and propagate to the inspection table."
  }

  assert {
    condition = (
      toset([for route in aws_route.shared_services_to_spoke : route.destination_cidr_block]) == toset(values(var.spoke_cidrs)) &&
      alltrue([for route in aws_route.shared_services_to_spoke :
        route.route_table_id == var.endpoint_route_table_id && route.transit_gateway_id == var.transit_gateway_id
      ])
    )
    error_message = "The endpoint subnet must send responses for both spokes back to the transit gateway."
  }

  assert {
    condition = (
      tomap({ for key, route in aws_route.spoke_default : key => route.route_table_id }) == var.workload_route_table_ids &&
      alltrue([for route in aws_route.spoke_default :
        route.destination_cidr_block == "0.0.0.0/0" && route.transit_gateway_id == var.transit_gateway_id
      ])
    )
    error_message = "Each workload route table must send its IPv4 default route to the transit gateway."
  }

  assert {
    condition = (
      aws_ec2_transit_gateway_route.spoke_to_inspection.transit_gateway_route_table_id == var.route_table_ids.spoke &&
      aws_ec2_transit_gateway_route.spoke_to_inspection.destination_cidr_block == "0.0.0.0/0" &&
      aws_ec2_transit_gateway_route.spoke_to_inspection.transit_gateway_attachment_id == var.firewall_attachment_id
    )
    error_message = "The spoke TGW route table must send its IPv4 default route to the firewall attachment."
  }

  assert {
    condition = (
      aws_ec2_transit_gateway_route.inspection_to_egress.transit_gateway_route_table_id == var.route_table_ids.inspection &&
      aws_ec2_transit_gateway_route.inspection_to_egress.destination_cidr_block == "0.0.0.0/0" &&
      aws_ec2_transit_gateway_route.inspection_to_egress.transit_gateway_attachment_id == var.attachment_ids.egress
    )
    error_message = "The inspection TGW route table must send its IPv4 default route to the egress attachment."
  }

  assert {
    condition = (
      aws_ec2_transit_gateway_route.egress_to_inspection.transit_gateway_route_table_id == var.route_table_ids.egress &&
      aws_ec2_transit_gateway_route.egress_to_inspection.destination_cidr_block == "0.0.0.0/0" &&
      aws_ec2_transit_gateway_route.egress_to_inspection.transit_gateway_attachment_id == var.firewall_attachment_id
    )
    error_message = "The egress TGW route table must send its IPv4 default route to the firewall attachment."
  }
}

run "reject_mismatched_spoke_keys" {
  command = plan

  module {
    source = "./modules/routing"
  }

  variables {
    workload_route_table_ids = { spoke_a = "rtb-00000000000000004", spoke_c = "rtb-00000000000000005" }
  }

  expect_failures = [var.workload_route_table_ids]
}
