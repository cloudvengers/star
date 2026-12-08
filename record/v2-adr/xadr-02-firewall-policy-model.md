# ~~xadr-02: Network Firewall 정책 모델 선택~~

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 현재 코드는 aws_networkfirewall_firewall_policy로 Classic 정책을 구성합니다. |
| 새 정책 모델 | Next Generation 정책은 접근 제어용 Firewall Engine과 침입 탐지·방지용 IPS Engine을 분리합니다. |
| 결정할 사항 | Classic 정책을 유지할지, Next Generation 정책으로 전환할지 결정합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 정책 구조 | 접근 제어와 침입 탐지·방지 규칙을 별도 엔진에서 관리할 필요가 있는지 확인합니다. |
| 구성 수단 | 지정한 AWS Provider로 새 정책을 생성·관리할 수 있는지 확인합니다. |
| 전환 영향 | 기존 연결 초기화와 규칙 전환 범위를 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | Classic 정책 유지 | 기존 Stateless·Stateful 정책과 규칙 그룹 사용 | **지원** · Classic 정책 생성·관리 (`aws_networkfirewall_firewall_policy`) 및 방화벽에 정책 ARN 연결 (`firewall_policy_arn`) |
| 2 | Next Generation 정책으로 전환 | Next Generation 정책(`FirewallPolicyV2`) 구성 | **미지원** · Next Generation 정책(`FirewallPolicyV2`)을 만드는 전용 리소스 없음<br>**지원** · 이미 생성한 정책의 ARN을 방화벽에 연결 (`firewall_policy_arn`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 상태 |
| --- | --- |
| 선택 결과 | 미결정 |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 정책 유형 전환 | Stateful 검사를 다시 시작하므로 기존 연결을 초기화할 수 있습니다. 관리형 규칙 그룹의 유형과 ARN도 변경 대상입니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 정책 생성 | FirewallPolicyV2를 생성하고 변경 상태를 관리할 구성 수단을 확인합니다. |
| 규칙 전환 | 사용자 규칙과 관리형 그룹의 유형·ARN·평가 순서를 확인합니다. |
| 통신 | 정책 교체 후 허용·차단 결과와 기존 연결의 재연결을 시험합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. Classic 정책 유지 | 현재 규칙 그룹을 계속 사용합니다. | Firewall Engine과 IPS Engine을 분리한 새 정책 구조를 제공하지 않습니다. | 현재 코드는 STRICT_ORDER를 사용합니다. |
| 2. Next Generation 정책으로 전환 | 접근 제어와 침입 탐지·방지 규칙을 별도 엔진에서 관리합니다. | 정책 유형을 바꾸면 기존 연결을 초기화할 수 있습니다. | 서비스는 기존 TGW 직접 연결 방화벽에 새 정책 연결을 지원합니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 정책 선택 | 하나의 방화벽은 Classic 정책 또는 Next Generation 정책 중 하나를 사용합니다. |
| 관리형 그룹 | Next Generation 정책은 IPS 유형 ARN과 ActionOrder 변형을 사용합니다. Classic 정책의 관리형 그룹은 stateful-rulegroup 유형 ARN을 사용합니다. |
| 지원 조건 | AWS Network Firewall은 기존 TGW 직접 연결 방화벽에 Next Generation 정책 연결을 지원합니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 현재 Classic 정책 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| Next Generation 정책 구조 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/firewall-policies-v2.html) |
| TGW 직접 연결의 정책 지원 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/tgw-firewall.html) |
| 정책 변경과 연결 영향 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/firewall-policy-v2-managing.html) |
| 관리형 그룹 유형 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/aws-managed-rule-groups-atd.html) |
| AWS 정책 ARN 연결 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/creating-firewall.html) |
| Provider Classic 정책 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkfirewall_firewall_policy) |
| Provider 정책 연결 구현 | [원문](https://github.com/hashicorp/terraform-provider-aws/blob/v6.73.0/internal/service/networkfirewall/firewall.go#L482-L495) |
| Provider 리소스 목록 | [원문](https://github.com/hashicorp/terraform-provider-aws/blob/v6.73.0/internal/service/networkfirewall/service_package_gen.go) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0005 | [문서](0005-stateful-default-actions.md) |
| ADR-0006 | [문서](0006-threat-rule-groups.md) |

