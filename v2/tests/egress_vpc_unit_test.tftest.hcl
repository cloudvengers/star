mock_provider "aws" {}

run "regional_nat_and_default_route" {
  command = plan

  module {
    source = "./modules/egress_vpc"
  }

  variables {
    availability_zone = "us-east-1a"
    project_name      = "network-test"
    egress_vpc_cidr   = "10.3.0.0/16"
  }

  override_resource {
    target          = aws_vpc.main
    override_during = plan
    values          = { id = "vpc-00000000000000001" }
  }

  override_resource {
    target          = aws_route_table.tgw
    override_during = plan
    values          = { id = "rtb-00000000000000001" }
  }

  override_resource {
    target          = aws_nat_gateway.main
    override_during = plan
    values = {
      id             = "nat-00000000000000001"
      route_table_id = "rtb-00000000000000002"
    }
  }

  assert {
    condition = (
      aws_nat_gateway.main.availability_mode == "regional" &&
      aws_nat_gateway.main.vpc_id == aws_vpc.main.id &&
      length(aws_nat_gateway.main.availability_zone_address) == 0
    )
    error_message = "The egress VPC must use a regional NAT gateway with automatic address allocation."
  }

  assert {
    condition = (
      aws_route.tgw_default.destination_cidr_block == "0.0.0.0/0" &&
      aws_route.tgw_default.route_table_id == aws_route_table.tgw.id &&
      aws_route.tgw_default.nat_gateway_id == aws_nat_gateway.main.id
    )
    error_message = "The egress attachment subnet must send its default route to the regional NAT gateway."
  }
}
