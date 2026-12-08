# ADR-0007: Network Firewall TLS 검사 적용 여부

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 현재 정책에는 TLS 검사 구성이 없습니다. 일부 사용자 규칙은 TLS SNI를 조건으로 사용합니다. |
| 검사 동작 | TLS 검사는 대상 통신을 복호화하고 내부 내용을 검사한 뒤 다시 암호화합니다. |
| 결정할 사항 | 현재 구성을 유지할지, 대상 주소와 포트를 지정하여 TLS 검사를 적용할지 결정합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 검사 범위 | 복호화할 통신의 소스·목적지 주소와 포트를 정합니다. |
| 인증서 | 검사에 사용할 인증서와 클라이언트의 인증서 신뢰 구성을 확인합니다. |
| 영향 | 기존 연결 중단, 지원 프로토콜, 추가 사용료와 초기 연결 지연을 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | TLS 복호화 검사 미적용 | 기존 TLS SNI 등 규칙 조건 유지 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | 범위를 지정한 TLS 검사 적용 | 방화벽 정책에 TLS 검사 구성 연결과 지정 범위의 복호화 검사 | **지원** · TLS 검사 구성을 만들고 정책에 연결한 뒤, 해당 정책을 방화벽에 지정 (`aws_networkfirewall_tls_inspection_configuration`, `tls_inspection_configuration_arn`, `firewall_policy_arn`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 2. 범위를 지정한 TLS 검사 적용 |
| 결정 이유 | 중앙 검사 경로에서 암호화한 통신의 내용까지 검사하여 위협 탐지 범위를 넓힙니다. 현재 정책의 TLS SNI 규칙은 서버 이름을 기준으로 통신을 평가합니다. 지정한 주소와 포트에 TLS 검사를 적용하면 Network Firewall이 트래픽을 복호화하고 HTTP 요청과 응답의 내용에 상태 기반 규칙을 적용할 수 있습니다. AWS는 2026년 6월 22일 공개한 송신 보안 가이드에서 HTTPS 연결에 숨은 데이터 유출 시도를 탐지하는 수단으로 TLS 복호화를 제시했습니다. AWS는 송신 트래픽의 민감도와 위험에 따라 검사 대상을 우선 선정하도록 권고합니다. [AWS 송신 보안 가이드](https://aws.amazon.com/blogs/security/prevent-data-exfiltration-aws-egress-controls-for-cloud-workloads/) · [AWS 송신 TLS 검사 권고](https://aws.amazon.com/blogs/security/tls-inspection-configuration-for-encrypted-egress-traffic-and-aws-network-firewall/) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| TLS 검사 적용 | 검사 범위에 일치하는 기존 연결이 중단됩니다. 클라이언트의 인증서 신뢰와 복호화 후 규칙 동작에 영향을 줍니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 인증서·프로토콜 | 인증서 신뢰와 대상 통신의 TLS 버전·프로토콜을 확인합니다. |
| 규칙 | 복호화 후에도 필요한 규칙이 일치하는지 확인합니다. TLS SNI 외의 TLS 키워드는 평가 조건이 달라집니다. |
| 업무 통신 | 검사 범위의 신규 연결, 재연결과 성능을 시험합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. TLS 복호화 검사 미적용 | 복호화용 인증서 신뢰 구성을 추가하지 않습니다. | 암호화한 내부 내용을 복호화하여 검사하지 않습니다. | — |
| 2. 범위를 지정한 TLS 검사 적용 | 복호화한 HTTP 등 내부 프로토콜에 규칙을 적용할 수 있습니다. | 적용 범위의 기존 연결을 중단합니다. 추가 검사 사용료가 발생하며 최초 연결 지연이 늘 수 있습니다. | 운영자가 인증서와 검사 범위, 규칙, 예외를 관리합니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 프로토콜 제약 | QUIC, StartTLS와 TLS 1.3의 Encrypted Client Hello에는 지원 제약이 있습니다. TLS로 식별하지 못한 검사 범위의 통신은 차단할 수 있습니다. |
| 정책 연결 | TLS 검사 구성을 포함한 새 정책을 생성하고 현재 방화벽에 연결합니다. |
| 비용 | TLS 검사에는 가용 영역별 추가 검사 사용료가 있습니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 현재 TLS 규칙과 정책 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| TLS 검사 제약과 기존 연결 영향 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/tls-inspection-considerations.html) |
| 인증서 조건 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/tls-inspection-certificate-requirements.html) |
| Provider TLS 구성 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkfirewall_tls_inspection_configuration) |
| Provider 정책 연결 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkfirewall_firewall_policy) |
| Provider 방화벽의 정책 연결 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkfirewall_firewall#argument-reference) |
| 방화벽 요금 | [원문](https://aws.amazon.com/network-firewall/pricing/) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0005 | [문서](0005-stateful-default-actions.md) |
| ADR-0006 | [문서](0006-threat-rule-groups.md) |

