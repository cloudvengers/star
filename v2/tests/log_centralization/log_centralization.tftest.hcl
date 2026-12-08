mock_provider "aws" {
  mock_resource "aws_kms_key" {
    override_during = plan
    defaults = {
      arn    = "arn:aws:kms:ap-northeast-2:111111111111:key/11111111-2222-3333-4444-555555555555"
      key_id = "11111111-2222-3333-4444-555555555555"
    }
  }
}

variables {
  account_id           = "111111111111"
  partition            = "aws"
  aws_region           = "ap-northeast-2"
  project_name         = "mock-network"
  log_reader_actions   = ["logs:GetLogEvents", "logs:StartQuery", "logs:GetQueryResults"]
  log_group_names      = ["/mock-network/network/flow/tgw", "/mock-network/egress-fw/tls"]
  reader_principal_arn = "arn:aws:iam::111111111111:user/test-deployer"
}

run "single_account_log_management" {
  command = plan

  module {
    source = "./modules/log_centralization"
  }

  assert {
    condition = (
      one(aws_kms_key.network_logs).enable_key_rotation &&
      output.kms_key_arn == one(aws_kms_key.network_logs).arn &&
      jsondecode(aws_iam_role.network_log_reader.assume_role_policy).Statement[0].Principal.AWS == var.reader_principal_arn &&
      toset(jsondecode(aws_iam_role_policy.network_log_reader.policy).Statement[1].Resource) == toset([
        "arn:aws:logs:ap-northeast-2:111111111111:log-group:/mock-network/network/flow/tgw",
        "arn:aws:logs:ap-northeast-2:111111111111:log-group:/mock-network/network/flow/tgw:*",
        "arn:aws:logs:ap-northeast-2:111111111111:log-group:/mock-network/egress-fw/tls",
        "arn:aws:logs:ap-northeast-2:111111111111:log-group:/mock-network/egress-fw/tls:*"
      ]) &&
      jsondecode(aws_iam_role_policy.network_log_reader.policy).Statement[2].Resource == output.kms_key_arn &&
      toset(jsondecode(one(aws_kms_key.network_logs).policy).Statement[1].Condition.ArnEquals["kms:EncryptionContext:aws:logs:arn"]) == toset([
        "arn:aws:logs:ap-northeast-2:111111111111:log-group:/mock-network/network/flow/tgw",
        "arn:aws:logs:ap-northeast-2:111111111111:log-group:/mock-network/egress-fw/tls"
      ]) &&
      jsondecode(one(aws_kms_key.network_logs).policy).Statement[2].Principal.Service == "cloudwatch.amazonaws.com" &&
      jsondecode(one(aws_kms_key.network_logs).policy).Statement[2].Condition.StringEquals["aws:SourceAccount"] == var.account_id
    )
    error_message = "The same account must centrally read only project logs, with a rotating key scoped to those logs and its CloudWatch alarms."
  }
}

run "service_encryption_without_extra_key" {
  command = plan

  module {
    source = "./modules/log_centralization"
  }

  variables {
    network_log_centralization = { encryption = "AWS_OWNED", reader_role_names = [] }
  }

  assert {
    condition = (
      length(aws_kms_key.network_logs) == 0 &&
      output.kms_key_arn == null &&
      length(jsondecode(aws_iam_role_policy.network_log_reader.policy).Statement) == 2
    )
    error_message = "Service encryption must retain scoped central read access without creating a customer key."
  }
}
