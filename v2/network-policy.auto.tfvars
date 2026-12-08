# Spoke ICMP 수신 범위
spoke_icmp_source_cidr = "10.0.0.0/8"

# 방화벽 경보 및 업무 트래픽 허용 규칙
firewall_alert_rules_file = "modules/firewall/rules/alerts.rules.tftpl"

firewall_business_rules = [
  {
    protocol         = "icmp"
    source           = "@SpokeSources"
    source_port      = "any"
    direction        = "<>"
    destination      = "@SpokeSources"
    destination_port = "any"
  },
  {
    protocol         = "http"
    source           = "@SpokeSources"
    source_port      = "any"
    direction        = "->"
    destination      = "any"
    destination_port = "80"
    domain           = "checkip.amazonaws.com"
  }
]
