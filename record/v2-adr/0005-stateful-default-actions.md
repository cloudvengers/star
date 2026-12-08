# ADR-0005: Network Firewall의 허용 목록과 기본 동작 선택

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 정책은 STRICT_ORDER를 사용하며 log_only 규칙 그룹만 참조합니다. 연결한 사용자 규칙의 동작은 alert입니다. |
| 현재 기본 동작 | 코드는 Stateful 기본 동작을 명시하지 않습니다. stream_exception_policy는 REJECT입니다. |
| 결정할 사항 | 현재 경고 규칙을 유지할지, 애플리케이션 계층의 기본 경고 또는 기본 차단을 추가할지 결정합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 업무 통신 | 허용할 VPC 간 통신과 인터넷 송신을 구분합니다. |
| 애플리케이션 | 분할된 TLS ClientHello·HTTP Host, 서버 배너와 TCP 제어 패킷의 처리 조건을 확인합니다. |
| 차단 범위 | 서버 방향 TCP·IP 통신과 양방향 통신 중 기본 차단 범위를 정합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 현재 경고 규칙 유지 | 기존 `log_only` 규칙 그룹 유지 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | 애플리케이션 계층 기본 경고 추가 | 양방향 또는 서버 방향의 애플리케이션 계층 기본 경고 기록 | **지원** · `STRICT_ORDER` 정책에서 양방향 또는 서버 방향 기본 경고 값을 AWS API에 전달 (`stateful_default_actions`의 `aws:alert_established_app_layer` 또는 `aws:alert_established_app_layer_to_server`) |
| 3 | 허용 목록과 양방향 기본 차단 적용 | 업무 허용 목록과 양방향 애플리케이션 계층 기본 차단 적용 | **지원** · `STRICT_ORDER` 정책에서 양방향 기본 차단 값을 AWS API에 전달 (`stateful_default_actions`의 `aws:drop_established_app_layer`) |
| 4 | 허용 목록과 서버 방향 기본 차단 적용 | 업무 허용 목록과 서버 방향 애플리케이션 계층 기본 차단 적용 | **지원** · `STRICT_ORDER` 정책에서 서버 방향 기본 차단 값을 AWS API에 전달 (`stateful_default_actions`의 `aws:drop_established_app_layer_to_server`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 4. 허용 목록과 서버 방향 기본 차단 적용 |
| 결정 이유 | AWS가 2026년 6월 22일 신규 방화벽 정책의 기본 Stateful 차단 동작을 양방향에서 서버 방향 전용으로 변경한 내용을 반영하여, Application drop established (server-directed only)를 선택합니다. AWS는 기존 양방향 기본 차단이 정상적인 서버→클라이언트 TCP 윈도 업데이트(Window Update), 연결 유지(Keep-alive), 연결 재설정(RST) 패킷을 차단하여 간헐적 연결 실패를 일으킬 수 있다는 점을 변경 사유로 명시했습니다. [AWS 변경 공지](https://aws.amazon.com/about-aws/whats-new/2026/06/aws-network-firewall-updates-default-drop-action/) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 기본 차단 적용 | 업무에 필요한 통신에는 허용 규칙이 필요합니다. 양방향 기본 차단은 서버 배너와 TCP 제어 패킷에도 영향을 줄 수 있습니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 예제 규칙 | egress_allow_list의 첫 drop 규칙이 VPC 간 통신에 적용되는지 확인하고 업무 허용 조건을 반영합니다. |
| 통신 유형 | VPC 간 통신, 인터넷 송신, 서버 배너, UDP·ICMP와 분할된 애플리케이션 패킷을 시험합니다. |
| 기본 동작 조합 | AWS가 허용하는 drop·alert 조합인지 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 현재 경고 규칙 유지 | 기본 차단을 추가하여 발생하는 통신 변경이 없습니다. | 현재 사용자 규칙은 일치한 위협 패턴을 직접 차단하지 않습니다. | 규칙 메시지의 blocked 문자열은 동작을 바꾸지 않습니다. |
| 2. 애플리케이션 계층 기본 경고 추가 | 기본 차단 동작에 대응하는 경고를 확인할 수 있습니다. | 경고 동작 자체는 해당 통신을 차단하지 않습니다. | 기존 정책의 다른 차단·연결 중단 설정은 별도로 적용합니다. |
| 3. 허용 목록과 양방향 기본 차단 적용 | 분할된 TLS ClientHello와 HTTP Host를 고려하여 미허용 통신을 차단합니다. | 서버 배너와 일부 TCP 제어 패킷도 차단할 수 있습니다. | 운영자는 업무 허용 규칙과 평가 순서를 관리합니다. |
| 4. 허용 목록과 서버 방향 기본 차단 적용 | 서버에서 클라이언트로 보내는 TCP·IP 패킷을 이 기본 동작으로 차단하지 않습니다. | UDP·ICMP에는 별도 허용 규칙이 필요합니다. | 양방향 기본 차단과 처리 범위가 다릅니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| egress_allow_list | egress_allow_list는 현재 정책에 연결하지 않습니다. 첫 규칙은 목적지가 HOME_NET인 서버 방향 통신을 차단합니다. 기본 Spoke 주소도 이 조건에 포함됩니다. |
| 기본 동작 값 | AWS API는 양방향과 _to_server 동작을 정의합니다. |
| AWS 기본 차단 설정 변경 | AWS는 2026년 6월 22일, 새로 생성하는 방화벽 정책의 기본 Stateful 동작을 Application drop established (bidirectional)에서 Application drop established (server-directed only)로 변경했다고 공지했습니다. [원문](https://aws.amazon.com/about-aws/whats-new/2026/06/aws-network-firewall-updates-default-drop-action/) |
| 변경 사유 | 기존 양방향 기본 차단은 서버→클라이언트의 정상 TCP 패킷인 윈도 업데이트(Window Update), 연결 유지(Keep-alive), 연결 재설정(RST)을 차단하여 원인 파악이 어려운 간헐적 연결 실패를 일으킬 수 있었습니다. AWS는 이 문제를 줄이기 위해 신규 정책의 기본값을 변경했습니다. [원문](https://aws.amazon.com/about-aws/whats-new/2026/06/aws-network-firewall-updates-default-drop-action/) |
| 기존 동작의 차단 시점 | 양방향 기본 차단에서는 TCP 연결 성립 후 명시적 pass 규칙이 허용하지 않은 패킷을 차단하고, 해당 연결의 이후 패킷도 차단합니다. 따라서 TCP 연결 성립 직후 pass 규칙이 적용되기 전에 도착하는 제어 패킷도 영향을 받을 수 있습니다. [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/suricata-rule-evaluation-order.html) |
| 변경 후 처리 | 서버 방향 기본 차단은 애플리케이션 계층 검사 후 pass 규칙에 일치하지 않는 클라이언트→서버 TCP·IP 통신을 차단합니다. 서버→클라이언트의 TCP 제어 패킷과 FTP·SMTP·SSH 등의 서버 배너는 이 기본 동작으로 차단하지 않으므로, 이를 위한 별도 pass 예외 규칙을 줄일 수 있습니다. [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/suricata-rule-evaluation-order.html) |
| 분할 요청 처리 | 서버 방향 기본 차단도 여러 패킷으로 나뉜 TLS ClientHello와 HTTP 요청을 처리합니다. TLS SNI 또는 HTTP Host를 확인한 뒤 해당 조건의 규칙을 적용합니다. [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/suricata-rule-evaluation-order.html) |
| UDP·ICMP 처리 | 서버 방향 기본 차단에서도 별도 허용 규칙이 없는 UDP·ICMP 통신은 방향과 관계없이 차단됩니다. 필요한 VPC 간 통신과 인터넷 송신에는 허용 규칙을 작성해야 합니다. [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/suricata-rule-evaluation-order.html) |
| 서버 방향 기본 차단의 구현 | 업무 허용 규칙을 정책에 연결합니다. 현재 코드는 이 기본 동작을 명시하지 않았습니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 현재 규칙·정책 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| 현재 주소 범위 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/variables.tf) |
| 기본 동작의 처리 범위 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/suricata-rule-evaluation-order.html) |
| 신규 정책의 기본 차단 설정 변경과 사유 | [원문](https://aws.amazon.com/about-aws/whats-new/2026/06/aws-network-firewall-updates-default-drop-action/) |
| AWS 정책 API | [원문](https://docs.aws.amazon.com/network-firewall/latest/APIReference/API_FirewallPolicy.html) |
| Provider 정책 구현 | [원문](https://github.com/hashicorp/terraform-provider-aws/blob/v6.73.0/internal/service/networkfirewall/firewall_policy.go) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0006 | [문서](0006-threat-rule-groups.md) |
| xadr-01 | [문서](xadr-01-route53-resolved-ip-validation.md) |
| xadr-02 | [문서](xadr-02-firewall-policy-model.md) |

