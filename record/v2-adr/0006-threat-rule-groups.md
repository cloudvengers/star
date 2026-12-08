# ADR-0006: Network Firewall 위협 규칙의 관리 방식 선택

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 현재 정책은 직접 작성한 log_only 규칙 그룹을 사용합니다. AWS 관리형 위협 규칙 그룹은 연결하지 않습니다. |
| 결정할 사항 | 사용자 규칙을 유지할지, AWS 관리형 위협 규칙 또는 Active Threat Defense를 추가할지 결정합니다. |
| 선택 관계 | AWS 관리형 위협 규칙과 Active Threat Defense는 함께 적용할 수 있습니다. 운영자는 그룹별 평가 순서와 업무 예외를 지정합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 규칙 관리 | 직접 유지할 규칙과 AWS가 갱신할 규칙의 범위를 정합니다. |
| 평가 순서 | 현재 STRICT_ORDER와 호환되는 규칙 그룹을 확인합니다. |
| 추가 조건 | Active Threat Defense의 처리 요금과 deep_threat_inspection의 서비스 로그 분석 허용 여부를 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 현재 사용자 규칙 유지 | 기존 `log_only` 규칙 그룹 유지 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | AWS 관리형 위협 규칙 추가 | 현재 정책에 `STRICT_ORDER` 호환 AWS 관리형 위협 규칙 그룹 연결 | **지원** · 위협 시그니처의 `StrictOrder` 그룹을 정책에 연결하고 평가 순서를 지정 (`stateful_rule_group_reference`), 필요 시 그룹의 차단 동작을 경고로 변경 (`override.action = "DROP_TO_ALERT"`) |
| 3 | Active Threat Defense 추가 | 현재 Classic 정책에 `AttackInfrastructureStrictOrder` 그룹 연결 | **지원** · `AttackInfrastructureStrictOrder` 그룹을 정책에 연결하고 평가 순서를 지정 (`stateful_rule_group_reference`), 필요 시 그룹의 차단 동작을 경고로 변경 (`override.action = "DROP_TO_ALERT"`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 2. AWS 관리형 위협 규칙 추가 + 3. Active Threat Defense 추가 |
| 결정 이유 | 중앙 검사 정책의 보안 강화를 위해 AWS 관리형 위협 규칙과 Active Threat Defense를 함께 추가합니다. AWS 관리형 위협 규칙은 악성코드·취약점 악용·피싱 등의 공격 패턴을 검사하며, Active Threat Defense는 Amazon 위협 인텔리전스에 기반한 공격 인프라의 IP·도메인·URL 지표를 검사합니다. 두 검사 방식을 함께 사용하여 현재 사용자 규칙의 위협 탐지 범위를 보완합니다. [위협 시그니처](https://docs.aws.amazon.com/network-firewall/latest/developerguide/aws-managed-rule-groups-threat-signature.html) · [Active Threat Defense](https://docs.aws.amazon.com/network-firewall/latest/developerguide/aws-managed-rule-groups-atd.html) · [위협 지표](https://docs.aws.amazon.com/network-firewall/latest/developerguide/atd-indicators.html) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 관리형 위협 규칙 적용 | AWS의 규칙 갱신이 해당 그룹을 사용하는 정책에 반영됩니다. 운영자는 업무 예외와 평가 순서를 관리합니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 그룹 | 대상 리전의 관리형 그룹 ARN과 평가 순서가 현재 정책에 맞는지 확인합니다. |
| 규칙 동작 | 경고 기록과 업무 통신을 확인한 뒤 적용할 동작을 정합니다. |
| 용량·비용 | 정책에 연결한 그룹의 용량과 추가 처리 요금을 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 현재 사용자 규칙 유지 | 운영자가 코드에 작성한 규칙과 변경 시점을 직접 관리합니다. | 운영자가 위협 규칙의 갱신을 담당합니다. 현재 규칙의 동작은 alert입니다. | — |
| 2. AWS 관리형 위협 규칙 추가 | AWS가 선택한 그룹의 위협 규칙을 갱신합니다. | 관리형 규칙 변경이 업무 통신에 영향을 줄 수 있습니다. 운영자가 그룹과 예외를 관리합니다. | DROP_TO_ALERT는 해당 관리형 그룹의 DROP만 경고로 바꿉니다. |
| 3. Active Threat Defense 추가 | AWS가 위협 인텔리전스로 확인한 공격 인프라의 규칙을 갱신합니다. | 추가 데이터 처리 요금이 발생합니다. 최대 규칙 용량은 15,000입니다. | deep_threat_inspection은 서비스 로그 분석을 허용하는 별도 설정입니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 허용 목록 | 관리형 위협 규칙을 추가해도 업무 허용 목록은 운영자가 관리합니다. |
| 정책 모델 | Next Generation 정책은 IPS 유형 ARN과 ActionOrder 변형을 사용합니다. Classic 정책은 stateful-rulegroup 유형 ARN을 사용합니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 현재 사용자 규칙 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| AWS 관리형 위협 규칙 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/aws-managed-rule-groups-threat-signature.html) |
| Active Threat Defense | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/aws-managed-rule-groups-atd.html) |
| DROP_TO_ALERT 적용 범위 | [원문](https://docs.aws.amazon.com/network-firewall/latest/APIReference/API_StatefulRuleGroupOverride.html) |
| Provider 정책 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkfirewall_firewall_policy) |
| 방화벽 요금 | [원문](https://aws.amazon.com/network-firewall/pricing/) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0005 | [문서](0005-stateful-default-actions.md) |
| xadr-02 | [문서](xadr-02-firewall-policy-model.md) |

