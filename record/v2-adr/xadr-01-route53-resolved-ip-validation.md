# ~~xadr-01: Route 53 Resolved IP Validation 적용 방식~~

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 현재 정책은 Route 53 Resolved IP Validation을 설정하지 않습니다. 같은 방화벽이 VPC 간 통신과 인터넷 통신을 검사합니다. |
| 검증 동작 | AWS Network Firewall이 새 연결의 목적지 IP를 Route 53 Resolver의 DNS 응답 기록과 대조합니다. |
| 결정할 사항 | 미적용 상태를 유지할지, 검증 실패에 ALERT·DROP·REJECT 중 어떤 동작을 적용할지 결정합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| DNS 경로 | 대상 VPC가 Route 53 Resolver를 사용하고 지정한 DNS Firewall 규칙 그룹에 연결하는지 확인합니다. |
| 검사 범위 | 소스 CIDR, 목적지 예외, DNS 기록 만료 후 동작을 정합니다. |
| 업무 통신 | DNS 응답 기록이 없는 내부 IP 연결을 허용할 필요가 있는지 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 미적용 유지 | DNS 응답 기록에 따른 연결 검증 미적용 유지 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | ALERT 적용 | 연결 차단 없이 검증 실패 기록 | **지원** · 검증 실패 내역을 기록하도록 설정 (`action = "ALERT"`), DNS Firewall 규칙 그룹·기록 만료 후 동작·검사할 출발지·제외할 목적지 설정 |
| 3 | DROP 적용 | 검증 실패 연결의 트래픽 드롭 | **지원** · 검증 실패 시 트래픽을 드롭하는 동작 지정 (`action = "DROP"`), DNS Firewall 규칙 그룹·기록 만료 후 동작·검사할 출발지·제외할 목적지 설정 |
| 4 | REJECT 적용 | 검증 실패 시 TCP 연결 재설정과 비TCP 트래픽 드롭 | **지원** · 검증 실패 시 TCP 연결을 재설정하고 비TCP 트래픽을 드롭하는 동작 지정 (`action = "REJECT"`), DNS Firewall 규칙 그룹·기록 만료 후 동작·검사할 출발지·제외할 목적지 설정 |

## 4. Decision Outcome(결정 결과)

| 항목 | 상태 |
| --- | --- |
| 선택 결과 | 미결정 |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| DROP 또는 REJECT 적용 | 검사 범위에 있는 내부 IP 연결도 DNS 응답 기록이나 목적지 예외가 없으면 차단할 수 있습니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 기록 공유 | 같은 DNS Firewall 규칙 그룹에 연결한 VPC 목록을 확인합니다. 이 VPC들은 DNS 응답 기록을 공유합니다. |
| 초기 적용 | AWS는 약 24시간의 ALERT 모드를 안내합니다. 차단 전환에 필요한 DNS 기록과 실패 내역을 확인합니다. |
| 내부 통신 | 기록이 없는 내부 IP 연결과 DNS 기록 만료 후 동작을 시험합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 미적용 유지 | DNS 응답 기록 유무에 따른 추가 통신 제약이 없습니다. | 연결 목적지가 DNS 응답 기록에 있는지 검사하지 않습니다. | — |
| 2. ALERT 적용 | 차단 전에 검증 실패 내역을 확인할 수 있습니다. | 검증 실패 자체로 통신을 차단하지 않습니다. | 다른 방화벽 규칙의 차단 동작은 유지합니다. |
| 3. DROP 적용 | DNS 응답 기록으로 검증하지 못한 연결을 차단합니다. | DNS를 사용하지 않는 내부 IP 연결도 검사 범위에 있으면 실패할 수 있습니다. | 검증 범위와 목적지 예외를 운영자가 정합니다. |
| 4. REJECT 적용 | TCP 연결을 재설정하여 검증 실패에 대응합니다. | 허용해야 하는 통신도 기록이나 예외가 없으면 중단할 수 있습니다. | TCP와 비TCP의 실패 처리 방식이 다릅니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 도메인 제한 | 정책 수준 검증은 특정 허용 도메인 목록을 대신하지 않습니다. 특정 도메인에는 별도의 resolved-domain 규칙이 필요합니다. |
| 공유 기록 | 연결한 VPC 중 하나가 확인한 목적지 IP는 다른 연결 VPC에도 유효한 기록이 됩니다. 이 방화벽을 통과하지 않는 연결 VPC의 기록도 포함합니다. |
| 가용 영역 | TGW 직접 연결 방화벽은 트래픽에 포함된 클라이언트의 가용 영역으로 DNS 기록을 검증합니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 현재 방화벽 정책 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| 검증과 DNS 기록 공유 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/route53-resolved-ip-validation-how-it-works.html) |
| 초기 적용과 가용 영역 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/route53-resolved-ip-validation-recommendations.html) |
| Provider 검증 설정 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkfirewall_firewall_policy) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0005 | [문서](0005-stateful-default-actions.md) |
| ADR-0002 | [문서](0002-availability-zones.md) |

