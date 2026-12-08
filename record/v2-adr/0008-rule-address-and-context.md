# ADR-0008: Network Firewall 규칙의 주소·리소스 조건 관리 방식

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 정책의 HOME_NET은 세 사설 주소 범위를 사용합니다. NAT 서브넷의 경로표는 두 Spoke CIDR에 대한 복귀 경로를 각각 TGW로 지정합니다. |
| 결정할 사항 | 규칙에 CIDR을 직접 작성할지, Prefix List를 참조할지, Context Store의 리소스 정보를 사용할지 결정합니다. |
| 선택 관계 | 규칙별로 조건을 선택할 수 있습니다. IP 주소 조건과 리소스 조건은 함께 사용할 수 있습니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 조건의 의미 | 주소 범위를 기준으로 검사할지, VPC·서브넷·보안 그룹 등의 리소스를 기준으로 검사할지 정합니다. |
| 목록 관리 | 동일한 주소 목록을 여러 규칙에서 참조할 필요가 있는지 확인합니다. |
| 구현 조건 | Provider 지원과 Context Store의 생성·연결 수단을 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | CIDR 직접 작성 | 코드 변수와 규칙에 CIDR 직접 지정 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | Prefix List 참조 | Prefix List에서 주소 목록 관리 및 규칙에서 참조 | **지원** · 방화벽 규칙에서 Prefix List를 IP 집합으로 참조할 수 있도록 ARN 지정 (`reference_sets.ip_set_references`) |
| 3 | Context Store 적용 | VPC·서브넷·보안 그룹·TGW 연결 ID를 규칙 조건으로 사용 | **미지원** · Context Store를 만들고 TGW에 연결하는 전용 리소스 없음<br>**미지원** · 방화벽 규칙 그룹에서 리소스 ID 목록(Context Set)을 설정하는 인수 없음 |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 2. Prefix List 참조 |
| 결정 이유 | 여러 방화벽 규칙에서 공통으로 사용하는 주소 범위(CIDR)를 고객 관리형 Prefix List 한 곳에서 관리합니다. 운영자가 목록에 주소 범위를 추가하거나 삭제하면 AWS Network Firewall이 해당 목록을 참조하는 규칙의 주소 조건에 변경을 자동으로 반영합니다. 이 방식은 같은 주소 범위를 규칙마다 지정하고 주소가 바뀔 때 각 규칙을 개별 수정하는 작업을 줄입니다. [AWS Prefix List 관리 문서](https://docs.aws.amazon.com/vpc/latest/userguide/managed-prefix-lists.html) · [AWS Network Firewall의 참조 자동 갱신](https://aws.amazon.com/blogs/security/keep-your-firewall-rules-up-to-date-with-network-firewall-features/) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| Prefix List 변경 | 변경한 주소 목록이 참조 규칙에 반영됩니다. TGW와 NAT 복귀 경로는 별도로 구성합니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 주소 범위 | Spoke 주소, HOME_NET, 방화벽 참조 목록과 NAT 복귀 경로의 범위를 대조합니다. |
| 목록 변경 | Prefix List 변경이 필요한 규칙에 반영되는지 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. CIDR 직접 작성 | 추가 참조 리소스를 구성하지 않습니다. | 주소가 바뀌면 해당 변수를 사용하지 않는 다른 규칙·경로도 따로 수정해야 합니다. | — |
| 2. Prefix List 참조 | 목록을 바꾸면 AWS Network Firewall이 참조 규칙에 변경 내용을 반영합니다. | 목록 변경이 참조하는 여러 규칙에 영향을 줍니다. | 운영자는 목록과 참조 관계를 관리합니다. TGW와 NAT 경로는 자동으로 바뀌지 않습니다. |
| 3. Context Store 적용 | 리소스 ID로 조건을 작성하며, 해당 리소스 범위에 새로 포함한 워크로드도 조건에 포함합니다. | Context Store의 생성·연결이 필요합니다. 목적지 조건은 TCP 규칙이 필요합니다. | TGW 직접 연결 모델과 Classic·Next Generation 정책을 지원합니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 복귀 경로 | 코드는 spoke_a_vpc_cidr와 spoke_b_vpc_cidr 입력값으로 두 복귀 경로를 생성합니다. 각 경로의 다음 홉은 TGW입니다. |
| Context Store 구성 | Context Store 생성과 TGW 연결을 관리할 수단이 필요합니다. Network Firewall은 TGW에 연결된 Context Store를 자동으로 찾습니다. |
| 프로토콜 | Context 기반 소스 조건은 모든 프로토콜에 사용할 수 있습니다. 목적지 조건은 응답에서 정보를 학습하므로 TCP 규칙이 필요합니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 현재 규칙과 HOME_NET | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| 주소 기본값 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/variables.tf) |
| 현재 복귀 경로 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/egress_vpc.tf) |
| IP 집합 참조 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/rule-groups-ip-set-references.html) |
| Provider 규칙 그룹 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkfirewall_rule_group) |
| Context 기반 규칙 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/context-aware-rules.html) |
| Context Store 생성과 TGW 연결 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/context-aware-rules-setup.html) |
| Provider Network Manager 리소스 목록 | [원문](https://github.com/hashicorp/terraform-provider-aws/blob/v6.73.0/internal/service/networkmanager/service_package_gen.go) |
| Context Set 규칙 형식 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/context-aware-rules-writing.html) |
| Provider 규칙 그룹 변환 | [원문](https://github.com/hashicorp/terraform-provider-aws/blob/v6.73.0/internal/service/networkfirewall/rule_group.go#L791-L826) |
| Context 전달과 학습 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/context-aware-rules-how-it-works.html) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0003 | [문서](0003-transit-gateway-routing.md) |
| ADR-0005 | [문서](0005-stateful-default-actions.md) |
| xadr-02 | [문서](xadr-02-firewall-policy-model.md) |

