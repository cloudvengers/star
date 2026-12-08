# ADR-0011: Network Firewall 상세 대시보드 적용 여부

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | FLOW·ALERT 로그를 CloudWatch Logs에 전달합니다. 상세 대시보드 설정은 없습니다. |
| 결정할 사항 | 현재 로그 조회 방식을 유지할지, Network Firewall 상세 대시보드를 활성화할지 결정합니다. |
| 시각화 범위 | 상세 대시보드는 방화벽 로그를 사용합니다. TGW·NAT 지표를 함께 표시하는 화면은 별도 구성입니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 조회 대상 | 주요 통신 주체, 장기 TCP 연결, 응답을 관측하지 못한 SYN, 드롭·거부 대상의 시각화가 필요한지 확인합니다. |
| 입력 로그 | 필요한 시각화에 맞는 FLOW·ALERT 전달 여부를 확인합니다. |
| 조회 조건 | 조회 권한과 범위, 로그 저장·조회 비용을 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 현재 로그 조회 유지 | 상세 대시보드 비활성 상태에서 기존 로그 조회 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | 상세 대시보드 활성화 | 기존 FLOW·ALERT 로그로 기본 시각화 조회 | **지원** · 방화벽 로그 구성에서 상세 모니터링 대시보드 활성화 (`enable_monitoring_dashboard`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 2. 상세 대시보드 활성화 |
| 결정 이유 | Network Firewall 상세 대시보드를 활성화하여 기존 FLOW·ALERT 로그를 시간 범위별로 시각화합니다. FLOW 로그에서는 주요 송수신 IP와 포트, SYN에 대한 SYN-ACK를 관측하지 못한 연결을 확인합니다. ALERT 로그에서는 드롭·거부된 연결의 수와 주요 대상을 확인합니다. 운영자는 이 정보를 사용해 트래픽이 집중된 대상과 연결 문제를 조사할 대상을 좁힐 수 있습니다. TGW와 NAT Gateway의 지표는 CloudWatch 모니터링에 별도로 추가하고, 감시 대상과 경보 방식은 ADR-0014에서 다룹니다. [AWS 방화벽 대시보드 시각화 항목](https://docs.aws.amazon.com/network-firewall/latest/developerguide/nwfw-detailed-monitoring-metrics.html) · [AWS TGW 지표](https://aws.amazon.com/documentation-overview/transit-gateway/) · [AWS NAT Gateway 모니터링](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-nat-gateway-cloudwatch.html) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 상세 대시보드 활성화 | 운영자가 enable_monitoring_dashboard와 조회 권한을 구성합니다. AWS는 전달한 로그에 따라 시각화를 제공합니다. |
| 조회 실행 | 대시보드 자체에는 Network Firewall 추가 요금이 없습니다. 로그 전달·저장·조회에는 서비스별 요금이 발생합니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 로그 유형 | FLOW·ALERT를 모두 전달하고 필요한 시각화를 조회할 수 있는지 확인합니다. |
| 권한·범위 | 조회 주체의 권한과 조회 시간 범위를 확인합니다. |
| 표시 내용 | 송수신 IP·포트·도메인과 드롭·거부 통계가 선택한 조회 범위의 원본 로그와 일치하는지 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 현재 로그 조회 유지 | 상세 대시보드 설정을 추가하지 않습니다. | 상세 대시보드가 제공하는 기본 시각화를 사용하지 않습니다. | 기존 로그 조회는 유지합니다. |
| 2. 상세 대시보드 활성화 | AWS가 제공하는 방화벽 로그 시각화를 사용합니다. | 로그 조회 권한과 조회에 따른 비용을 관리해야 합니다. | FLOW 또는 ALERT 하나로 해당 유형의 시각화를 사용하며, 전체 시각화에는 두 유형이 필요합니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 지원 목적지 | 상세 대시보드는 CloudWatch Logs 또는 S3의 방화벽 로그를 조회합니다. |
| S3 조건 | S3 로그를 조회하면 방화벽과 같은 리전의 버킷과 Athena 조회 권한이 필요합니다. |
| 표시 범위 | FLOW 시각화에는 350초를 초과한 TCP 연결과 SYN-ACK를 관측하지 못한 TCP 흐름이 포함됩니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 로그 구성 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| 대시보드 조건 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/nwfw-detailed-monitoring.html) |
| 시각화 범위 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/nwfw-detailed-monitoring-metrics.html) |
| 조회 조건 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/nwfw-using-dashboard.html) |
| 대시보드 요금 | [원문](https://aws.amazon.com/about-aws/whats-new/2025/06/aws-network-firewall-monitoring-dashboard/) |
| Provider 로그 구성 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkfirewall_logging_configuration) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0010 | [문서](0010-firewall-log-retention-and-types.md) |
| ADR-0014 | [문서](0014-network-metric-alarms.md) |

