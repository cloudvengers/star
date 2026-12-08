# Centralized Network ADR

| 항목 | 내용 |
| --- | --- |
| 대상 구성 | [v1 pre_deployed](../v1/transit_gateway_attached_firewall/pre_deployed/) |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |

| 문서 번호 | 주제 |
| --- | --- |
| 0001 | [NAT Gateway 방식 선택](0001-nat-gateway.md) |
| 0002 | [TGW 연결과 Network Firewall의 가용 영역 선택](0002-availability-zones.md) |
| 0003 | [Transit Gateway의 경로 선택 방식](0003-transit-gateway-routing.md) |
| 0004 | [Cloud WAN Service Insertion 적용 여부](0004-cloud-wan-service-insertion.md) |
| 0005 | [Network Firewall의 허용 목록과 기본 동작 선택](0005-stateful-default-actions.md) |
| 0006 | [Network Firewall 위협 규칙의 관리 방식 선택](0006-threat-rule-groups.md) |
| 0007 | [Network Firewall TLS 검사 적용 여부](0007-tls-inspection.md) |
| 0008 | [Network Firewall 규칙의 주소·리소스 조건 관리 방식](0008-rule-address-and-context.md) |
| 0009 | [중앙 SSM 엔드포인트와 Route 53 Profiles 적용 여부](0009-centralized-ssm-endpoints.md) |
| 0010 | [Network Firewall 로그 유형과 보관 기간 선택](0010-firewall-log-retention-and-types.md) |
| 0011 | [Network Firewall 상세 대시보드 적용 여부](0011-firewall-monitoring-dashboard.md) |
| 0012 | [Network Firewall 트래픽 분석 모드 적용 여부](0012-firewall-traffic-analysis.md) |
| 0013 | [중앙 네트워크 흐름 로그의 수집 범위 선택](0013-network-flow-logs.md) |
| 0014 | [중앙 네트워크 지표와 경보 방식 선택](0014-network-metric-alarms.md) |
| 0015 | [CloudWatch Logs 조직 중앙화 적용 여부](0015-cloudwatch-logs-centralization.md) |
| 0016 | [CloudWatch Logs 필드 인덱스 적용 여부](0016-cloudwatch-log-field-indexes.md) |
| 0017 | [Network Firewall API 감사 기록 방식 선택](0017-network-api-audit.md) |
| 0018 | [Network Firewall의 AWS Config 규칙 적용 여부](0018-network-firewall-config-rules.md) |
| 0019 | [TGW Network Manager 등록 여부](0019-transit-gateway-network-manager.md) |
| 0020 | [Reachability Analyzer 적용 여부](0020-network-reachability-analysis.md) |
| xadr-01 | [~~Route 53 Resolved IP Validation 적용 방식~~](xadr-01-route53-resolved-ip-validation.md) |
| xadr-02 | [~~Network Firewall 정책 모델 선택~~](xadr-02-firewall-policy-model.md) |
| xadr-03 | [~~Automated Internet Firewall 적용 여부~~](xadr-03-automated-internet-firewall.md) |
