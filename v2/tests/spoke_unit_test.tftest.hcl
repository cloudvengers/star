mock_provider "aws" {}

run "spoke_instance" {
  command = plan

  module {
    source = "./modules/spoke"
  }

  variables {
    spoke_name                  = "spoke-a"
    project_name                = "test"
    vpc_cidr                    = "10.1.0.0/16"
    egress_vpc_cidr             = "10.3.0.0/16"
    spoke_icmp_source_cidr      = "192.0.2.0/24"
    firewall_ca_certificate_pem = "-----BEGIN CERTIFICATE-----\nTEST-CA\n-----END CERTIFICATE-----\n"
    instance_type               = "t3.micro"
    ami_id                      = "ami-0123456789abcdef0"
    availability_zone           = "us-west-2b"
  }

  assert {
    condition = toset(flatten([
      for rule in aws_security_group.main.ingress : rule.cidr_blocks if rule.protocol == "icmp"
    ])) == toset(["192.0.2.0/24", var.egress_vpc_cidr])
    error_message = "ICMP ingress must allow the selected source CIDR and the egress VPC."
  }

  assert {
    condition = (
      aws_instance.main.ami == var.ami_id && aws_instance.main.instance_type == var.instance_type &&
      aws_instance.main.metadata_options[0].http_tokens == "required" && one(aws_instance.main.root_block_device).encrypted &&
      aws_instance.main.iam_instance_profile == aws_iam_instance_profile.main.name &&
      aws_iam_role_policy_attachment.ssm.role == aws_iam_instance_profile.main.role &&
      aws_iam_role_policy_attachment.ssm.policy_arn == "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
    )
    error_message = "Each spoke must use the supplied AMI and type, IMDSv2, encrypted storage and its own Systems Manager instance profile."
  }

  assert {
    condition = (
      startswith(aws_instance.main.user_data, "#cloud-config\n") &&
      yamldecode(trimprefix(aws_instance.main.user_data, "#cloud-config\n")).ca_certs.trusted == [var.firewall_ca_certificate_pem]
    )
    error_message = "Each spoke must install the supplied public inspection CA through cloud-init."
  }
}
