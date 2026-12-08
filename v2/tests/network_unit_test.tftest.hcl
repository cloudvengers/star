mock_provider "tls" {}

mock_provider "aws" {
  mock_resource "aws_ec2_network_insights_analysis" {
    override_during = plan
    defaults        = { status = "succeeded", path_found = true }
  }

  mock_data "aws_caller_identity" {
    defaults = { account_id = "111111111111", arn = "arn:aws:iam::111111111111:user/test-deployer" }
  }

  mock_data "aws_iam_roles" {
    defaults = { arns = [], names = [] }
  }

  mock_data "aws_iam_session_context" {
    defaults = { issuer_arn = "arn:aws:iam::111111111111:user/test-deployer" }
  }

  mock_data "aws_partition" {
    defaults = { partition = "aws" }
  }

  mock_data "aws_availability_zone" {
    defaults = { zone_id = "use1-az1" }
  }
}

variables {
  aws_region        = "us-east-1"
  availability_zone = "us-east-1a"
  spoke_a_vpc_cidr  = "172.20.0.0/16"
  spoke_b_vpc_cidr  = "192.168.0.0/16"
}

run "reject_overlapping_spoke_a" {
  command = plan

  variables {
    spoke_a_vpc_cidr = "10.3.0.0/16"
  }

  expect_failures = [var.egress_vpc_cidr]
}

run "reject_overlapping_spoke_b" {
  command = plan

  variables {
    spoke_b_vpc_cidr = "10.3.0.0/16"
  }

  expect_failures = [var.egress_vpc_cidr]
}

run "reject_overlapping_egress_vpc" {
  command = plan

  variables {
    egress_vpc_cidr = "10.3.0.0/16"
  }

  expect_failures = [var.egress_vpc_cidr]
}
