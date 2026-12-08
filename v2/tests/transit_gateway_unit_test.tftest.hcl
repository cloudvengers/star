mock_provider "aws" {}

run "global_network_registration" {
  command = plan

  module {
    source = "./modules/transit_gateway"
  }

  variables {
    project_name = "network-test"
    vpc_attachments = {
      spoke_a         = { vpc_id = "vpc-00000000000000001", subnet_id = "subnet-00000000000000001" }
      spoke_b         = { vpc_id = "vpc-00000000000000002", subnet_id = "subnet-00000000000000002" }
      egress          = { vpc_id = "vpc-00000000000000003", subnet_id = "subnet-00000000000000003" }
      shared_services = { vpc_id = "vpc-00000000000000004", subnet_id = "subnet-00000000000000004" }
    }
  }

  override_resource {
    target          = aws_ec2_transit_gateway.main
    override_during = plan
    values = {
      id  = "tgw-00000000000000001"
      arn = "arn:aws:ec2:us-east-1:123456789012:transit-gateway/tgw-00000000000000001"
    }
  }

  override_resource {
    target          = aws_networkmanager_global_network.main
    override_during = plan
    values          = { id = "global-network-00000000000000001" }
  }

  assert {
    condition = (
      aws_networkmanager_transit_gateway_registration.main.global_network_id == aws_networkmanager_global_network.main.id &&
      aws_networkmanager_transit_gateway_registration.main.transit_gateway_arn == aws_ec2_transit_gateway.main.arn
    )
    error_message = "The registration must connect the project transit gateway to the new global network."
  }

  assert {
    condition = alltrue([for key, attachment in aws_ec2_transit_gateway_vpc_attachment.main :
      attachment.vpc_id == var.vpc_attachments[key].vpc_id &&
      attachment.subnet_ids == toset([var.vpc_attachments[key].subnet_id]) &&
      attachment.transit_gateway_id == aws_ec2_transit_gateway.main.id &&
      attachment.appliance_mode_support == (key == "egress" ? "enable" : null)
    ])
    error_message = "Each TGW attachment must use the selected VPC and subnet. Egress needs appliance mode."
  }
}
