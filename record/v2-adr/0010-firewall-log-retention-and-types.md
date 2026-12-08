# ADR-0010: Network Firewall 로그 유형과 보관 기간 선택

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | Network Firewall은 FLOW·ALERT 로그를 각각 CloudWatch Logs 로그 그룹에 전달합니다. 보관 기간 변수의 기본값은 30일입니다. |
| 결정할 사항 | 현재 보관 기간을 유지할지 변경할지, TLS 검사를 적용하는 경우 TLS 로그를 추가할지 결정합니다. |
| 선택 관계 | 보관 기간 선택과 TLS 로그 추가는 함께 적용할 수 있습니다. ADR-0007에서 범위를 지정한 TLS 검사 적용을 결정했습니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 조회 기간 | 통신 분석과 사건 확인에 필요한 로그 조회 기간을 정합니다. |
| 기록 범위 | FLOW·ALERT와 별도로 TLS 오류·인증서 폐지 확인 실패를 기록할 필요가 있는지 확인합니다. |
| 관리 조건 | 보관 기간, 조회 권한과 로그 전달·저장 비용을 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 현재 로그와 30일 보관 유지 | FLOW·ALERT의 현재 목적지와 기본 보관 기간 30일 유지 | **지원** · FLOW·ALERT 로그의 전달 목적지 지정 및 CloudWatch Logs 로그 그룹의 보관 기간 30일 설정 (`aws_networkfirewall_logging_configuration`, `retention_in_days`) |
| 2 | 보관 기간 변경 | 필요한 조회 기간에 맞춰 FLOW·ALERT 로그 그룹의 보관 기간 변경 | **지원** · FLOW·ALERT 로그의 전달 목적지 지정 및 CloudWatch Logs 로그 그룹의 보관 일수 변경 (`aws_networkfirewall_logging_configuration`, `retention_in_days`) |
| 3 | TLS 로그 추가 | TLS 검사 적용 시 TLS 로그 목적지 추가 | **지원** · TLS 검사 로그의 전달 목적지 설정 (`aws_networkfirewall_logging_configuration`의 `log_type = "TLS"`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 1. 현재 로그와 30일 보관 유지 + 3. TLS 로그 추가 |
| 결정 이유 | FLOW·ALERT 로그의 기존 전달 목적지와 30일 보관을 유지하여 트래픽 흐름과 방화벽 규칙 경고를 계속 조회합니다. ADR-0007에 따라 지정한 통신에 TLS 복호화 검사를 적용하므로, 검사 과정에서 연결이 재설정되는 원인을 확인할 수 있도록 TLS 로그를 추가합니다. 예를 들어 클라이언트가 서버 이름 표시(SNI)를 보내지 않거나 SNI가 서버 인증서의 이름과 일치하지 않으면, Network Firewall은 해당 오류와 출발지·목적지 IP 주소 및 포트를 기록합니다. 운영자는 이 기록으로 어떤 연결에서 TLS 오류가 발생했는지 확인할 수 있습니다. [AWS 방화벽 로그 유형](https://docs.aws.amazon.com/network-firewall/latest/developerguide/firewall-logging.html) · [AWS TLS 검사 로그](https://docs.aws.amazon.com/network-firewall/latest/developerguide/tls-inspection-logging.html) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 보관 기간 변경 | 변경한 보관 기간에 따라 조회할 수 있는 로그 기간과 저장량이 달라집니다. |
| TLS 로그 추가 | TLS 검사 설정이 필요합니다. 인증서 폐지 확인 실패를 기록하려면 아웃바운드 검사와 인증서 폐지 상태 확인도 활성화해야 합니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 보관 설정 | 두 로그 그룹의 보관 기간과 필요한 조회 기간이 일치하는지 확인합니다. |
| 로그 전달 | FLOW·ALERT가 지정한 목적지에 도착하는지 확인합니다. |
| TLS 사건 | TLS 검사를 적용한 경우 오류와 인증서 폐지 확인 실패의 로그 생성·전달을 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 현재 로그와 30일 보관 유지 | 현재 로그 전달과 기본 보관 조건을 유지합니다. | 30일보다 오래된 로그를 이 보관 설정으로 유지하지 않습니다. | 30일은 코드의 기본값이며 실제 입력값은 별도로 확인합니다. |
| 2. 보관 기간 변경 | 필요한 조회 기간에 맞춰 보관 조건을 지정합니다. | 운영자가 조회 필요 기간과 저장량을 관리합니다. | 조회 권한은 보관 기간과 별도로 관리합니다. |
| 3. TLS 로그 추가 | TLS 오류와 인증서 폐지 확인 실패의 기록을 확인할 수 있습니다. | TLS 검사와 로그 목적지를 구성해야 합니다. | AWS는 해당 사건이 발생할 때 로그를 생성합니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 현재 TLS 구성 | 현재 코드에는 TLS 검사 설정과 TLS 로그 목적지가 없습니다. |
| 결정 범위 | 이 ADR은 로그 유형과 보관 기간을 다룹니다. TLS 복호화 검사 적용 여부는 변경하지 않습니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 로그 구성 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| 보관 기간 기본값 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/variables.tf) |
| Provider 로그 그룹 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/cloudwatch_log_group) |
| Provider 방화벽 로그 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkfirewall_logging_configuration) |
| TLS 로그 조건 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/tls-inspection-logging.html) |
| 로그 요금 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/firewall-logging-pricing.html) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0007 | [문서](0007-tls-inspection.md) |
| ADR-0011 | [문서](0011-firewall-monitoring-dashboard.md) |
| ADR-0015 | [문서](0015-cloudwatch-logs-centralization.md) |

