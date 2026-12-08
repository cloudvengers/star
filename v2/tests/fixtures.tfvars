firewall_prefix_lists = {
  Clients = { address_family = "IPv4", max_entries = 4, cidrs = ["192.0.2.0/24"] }
}
firewall_alert_source = "$HOME_NET"
firewall_business_rules = [
  { protocol = "tls", source = "@Clients", source_port = "any", direction = "->", destination = "198.51.100.0/24", destination_port = "443", domain = "app.example.test" }
]
firewall_group_priorities = { log_only = 10, business = 40 }
firewall_managed_groups = {
  ThreatSignaturesMalwareStrictOrder = { priority = 20, action = "DROP_TO_ALERT" }
  AttackInfrastructureStrictOrder    = { priority = 30, action = "DEFAULT" }
}
firewall_atd_deep_threat_inspection = false
firewall_tls_inspection = {
  direction                 = "OUTBOUND"
  certificate_authority_arn = "arn:aws:acm:us-east-1:123456789012:certificate/11111111-2222-3333-4444-555555555555"
  server_certificate_arns   = []
  revocation                = { revoked = "REJECT", unknown = "DROP" }
  scopes = [{
    sources           = ["192.0.2.0/24"]
    destinations      = ["198.51.100.0/24"]
    source_ports      = [{ from = 1024, to = 65535 }]
    destination_ports = [{ from = 443, to = 443 }]
  }]
}

firewall_tls_log_retention_days = 14

network_flow_logs = {
  groups            = { "/mock/network/flows" = 7 }
  reader_role_names = ["mock-flow-reader"]
  tgw               = { gateway = "/mock/network/flows" }
  regional_nat      = { log_group = "/mock/network/flows", traffic_type = "ALL" }
  user              = { "vpc.spoke_a" = { log_group = "/mock/network/flows", traffic_type = "ALL" } }
}
network_alarm_policy = {
  tgw_targets         = ["gateway"]
  nat_zones           = ["ap-northeast-2a"]
  zero_denominator    = "missing"
  email_subscriptions = ["alerts@example.test"]
  alarms = {
    for key in ["no_route", "blackhole", "port_allocation", "drop_percent"] : key => {
      threshold = 2, comparison = "GreaterThanThreshold", period = 60, evaluation_periods = 2, datapoints_to_alarm = 1
      missing   = "missing", alarm_actions = [], ok_actions = [], insufficient_data_actions = []
    }
  }
}
network_log_centralization = {
  encryption        = "CUSTOMER_MANAGED"
  reader_role_names = []
}
firewall_config = {
  role_type      = "customer"
  resource_types = ["AWS::NetworkFirewall::Firewall"]
  bucket_name    = "mock-network-firewall-config-test"
}
network_analysis_paths = {
  ssm = { source = "instance.spoke_a", destination = "endpoint.ssm", protocol = "tcp", destination_port = 443, expected_reachable = true }
}
