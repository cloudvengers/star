# v1 Transit Gateway-Attached Firewall

This Terraform configuration connects two spoke VPCs and an egress VPC to AWS Network Firewall through a native Transit Gateway attachment in one Availability Zone.

![Full Deployment Architecture](../tgw-native-attach-full.png)

## Architecture Overview

AWS Network Firewall attaches directly to the Transit Gateway. Each spoke has its own Systems Manager endpoints. Both spokes share the zonal NAT gateway in the egress VPC.

### Code layout

| Function | Files |
|---|---|
| Spoke VPC and EC2 | [Network](modules/spoke/network.tf), [workload](modules/spoke/workload.tf), [IAM](modules/spoke/iam.tf), [endpoints](modules/spoke/endpoints.tf), [subnet routing](modules/spoke/routing.tf) |
| Egress VPC | [Network](modules/egress_vpc/network.tf), [internet and NAT gateways](modules/egress_vpc/gateways.tf), [routes](modules/egress_vpc/routing.tf) |
| Transit Gateway and routing | [Gateway and attachments](modules/transit_gateway/main.tf), [route tables](modules/transit_gateway/route_tables.tf), [associations and propagation](modules/routing/tgw_attachments.tf), [TGW routes](modules/routing/tgw_routes.tf), [VPC routes](modules/routing/vpc_routes.tf) |
| Firewall | [Firewall and policy](modules/firewall/main.tf), [rule groups](modules/firewall/rules.tf), [log delivery](modules/firewall/logging.tf) |
| Observability | [Flow logs](modules/observability/flow_logs.tf), [alarms](modules/observability/alarms.tf), [reachability analysis](modules/observability/reachability.tf) |
| Central log access | [Encryption](modules/log_centralization/encryption.tf), [reader roles](modules/log_centralization/read_access.tf) |

## Resources Created

### Transit Gateway
Central routing hub connecting all VPCs with three route tables:
- **Spoke Route Table** - Associated with spoke VPC attachments, routes all traffic to firewall attachment
- **Inspection Route Table** - Associated with firewall attachment, routes to egress VPC or spoke VPCs
- **Egress Route Table** - Associated with egress VPC attachment, routes all traffic to firewall attachment

### AWS Network Firewall
Network Firewall with Transit Gateway native attachment:
- Firewall with Transit Gateway attachment (network function)
- The active strict-order policy references `log_only`, with 14 rules in [alerts.rules](modules/firewall/rules/alerts.rules). The policy sets `StreamExceptionPolicy` to `REJECT` for stream exceptions.
- Terraform creates `egress_allow_list` from 28 rules in [egress_allow_list.rules](modules/firewall/rules/egress_allow_list.rules). This group has no association with the firewall policy.
- CloudWatch logging for flow and alert logs

### Spoke VPCs (Spoke A and Spoke B)
Each spoke contains:
- Workload subnets with x86_64 Amazon Linux 2023 EC2 instances
- Transit Gateway attachment subnets
- Private `ssm` and `ssmmessages` interface endpoints for Session Manager
- Route tables directing traffic to Transit Gateway

### Egress VPC
Centralized VPC providing internet access:
- **Public Subnet** - Contains NAT Gateway
- **Transit Gateway Subnet** - Attachment point for Transit Gateway

## Traffic Flow

**East-West Traffic (Spoke to Spoke)**
1. Traffic originates from Spoke VPC workload
2. VPC route table sends traffic to Transit Gateway
3. Spoke route table directs traffic to Network Firewall attachment
4. Firewall inspects traffic and returns to Transit Gateway
5. Transit Gateway forwards to destination Spoke VPC

**Egress Traffic (Internet-bound)**
1. Traffic originates from Spoke VPC workload
2. VPC route table sends traffic to Transit Gateway
3. Spoke route table directs traffic to Network Firewall attachment
4. Firewall inspects traffic and forwards traffic back to Transit Gateway
5. Inspection route table sends traffic to Egress VPC
6. NAT Gateway in Egress VPC provides internet access via Internet Gateway
7. For replies, NAT restores the spoke destination. The public subnet routes each spoke CIDR to Transit Gateway for return inspection.

## Before deployment

Use Terraform 1.11 or later and initialize with the supplied provider lock file. Cross-variable validation requires Terraform 1.9, and the bundled mock tests use plan-time overrides introduced in 1.11. The AWS provider constraint is `~> 6.31`. [Variable validation](https://www.hashicorp.com/en/blog/terraform-1-9-enhances-input-variable-validations) · [Terraform 1.11 release](https://github.com/hashicorp/terraform/releases/tag/v1.11.0)

Terraform loads the deployment inputs from [terraform.tfvars](terraform.tfvars). The AWS provider uses the account selected by the current credentials. Confirm capacity and create permissions for the selected Region before deployment.

Choose a unique `project_name` within the account. IAM role names are account-wide. Existing state address mappings are in [moved.tf](moved.tf). The AMI lookup uses AWS's regional public x86_64 AL2023 parameter. A change in its value can replace both instances on a later apply. [Amazon Linux 2023 AMIs](https://docs.aws.amazon.com/linux/al2023/ug/ec2.html)

The spoke instance profiles use `AmazonSSMManagedInstanceCore`. The endpoint security groups accept TCP 443 from the respective spoke. Use SSM Agent 3.3.40.0 or later with access to `ssmmessages`. AWS Regions launched in 2024 or later support only `ssmmessages` for agent messaging. Confirm that the selected AMI has a current SSM Agent and that the operator has permission to start a session. [SSM endpoint behavior](https://docs.aws.amazon.com/systems-manager/latest/userguide/systems-manager-setting-up-messageAPIs.html) · [SSM instance policy](https://docs.aws.amazon.com/aws-managed-policy/latest/reference/AmazonSSMManagedInstanceCore.html)

## Local validation

Run these commands from this directory. The bundled tests supply their own variables, use a mock AWS provider and run in plan mode. They check Terraform configuration and planned values. Actual AWS API acceptance, IAM permissions, traffic, SSM sessions and Suricata rule behavior require runtime verification.

```bash
terraform fmt -check -recursive
terraform init -backend=false -input=false
terraform validate
terraform test
```

## Deployment Instructions

1. Review the three values in `terraform.tfvars` and confirm that the existing AWS credentials select the intended account.
2. Run `terraform init`.
3. Run `terraform plan -out=deployment.tfplan` and review the changes.
4. To deploy the reviewed plan, run `terraform apply deployment.tfplan`.

## Post-Deployment

After deployment completes:
1. Connect to EC2 instances via AWS Systems Manager Session Manager
2. Test East-West connectivity between spoke VPCs
3. Test egress connectivity to the internet
4. Review CloudWatch logs for traffic inspection events
5. Customize firewall rules based on security requirements

## Variables

| Name | Description | Default |
|------|-------------|---------|
| aws_region | Target AWS Region | Required |
| project_name | Unique suffix of 1–51 letters, digits or hyphens | tgw-attached-fw |
| availability_zone | Standard AZ name in the selected Region | Required |
| instance_type | x86_64 EC2 instance type offered in the selected AZ | t2.micro |
| spoke_a_vpc_cidr | CIDR for Spoke A VPC | 10.1.0.0/16 |
| spoke_b_vpc_cidr | CIDR for Spoke B VPC | 10.2.0.0/16 |
| egress_vpc_cidr | CIDR for Egress VPC | 100.64.0.0/16 |
| log_retention_days | CloudWatch Logs retention in days (0 retains indefinitely) | 30 |
| home_net_cidrs | HOME_NET CIDRs for firewall policy | ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"] |

[variables.tf](variables.tf) also defines flow log targets, alarm policies, reachability paths and central log access.

Each VPC input must be a different canonical IPv4 `/16` network. The subnet expressions add 8 prefix bits for workload or public subnets and 12 for attachment subnets. A `/16` produces a `/24` and a `/28`. AWS allows VPC and subnet prefixes from `/16` through `/28`. A longer VPC prefix would produce an unsupported attachment subnet. TGW routing also requires non-overlapping VPCs. [AWS subnet sizing](https://docs.aws.amazon.com/vpc/latest/userguide/subnet-sizing.html) · [VPC CIDR restrictions](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-cidr-blocks.html) · [TGW VPC attachments](https://docs.aws.amazon.com/vpc/latest/tgw/tgw-vpc-attachments.html)

Review ICMP access and `HOME_NET` separately when changing CIDRs. The instance security groups allow inbound ICMP from `10.0.0.0/8` and the egress VPC CIDR. A spoke outside those ranges may have a valid route while its peer rejects its ping. `HOME_NET` accepts a nonempty list of CIDRs. Its default includes both default spokes and excludes the default egress CIDR. Select the policy's inspection scope for your networks.

## Outputs

| Name | Description |
|------|-------------|
| transit_gateway_id | Transit Gateway ID |
| spoke_a_instance_id | Spoke A EC2 Instance ID for testing |
| spoke_b_instance_id | Spoke B EC2 Instance ID for testing |
| spoke_a_security_group_id | Spoke A Security Group ID |
| spoke_b_security_group_id | Spoke B Security Group ID |
| egress_tgw_route_table_id | Egress TGW Subnet Route Table ID |
| egress_public_route_table_id | Egress Public Subnet Route Table ID |
| tgw_egress_route_table_id | TGW Egress Route Table ID |
| egress_vpc_attachment_id | Egress VPC TGW Attachment ID |
| firewall_arn | Network Firewall ARN |
| firewall_tgw_attachment_id | Firewall TGW Attachment ID |

[outputs.tf](outputs.tf) also exports the alarm topic, log group names, log reader role, log encryption key and spoke endpoint network interface IDs.

## Important Notes

- **Single AZ** — The spoke workloads and the zonal NAT gateway use the configured Availability Zone.
- **Appliance mode** — The egress VPC attachment enables appliance mode.

## Additional Resources

- [AWS Network Firewall Documentation](https://docs.aws.amazon.com/network-firewall/)
- [AWS Network Firewall Best Practices Guide](https://aws.github.io/aws-security-services-best-practices/guides/network-firewall/)
- [Transit Gateway-Attached Firewalls](https://docs.aws.amazon.com/network-firewall/latest/developerguide/tgw-firewall.html)
- [Deployment models for AWS Network Firewall Blog](https://aws.amazon.com/blogs/networking-and-content-delivery/deployment-models-for-aws-network-firewall/)
