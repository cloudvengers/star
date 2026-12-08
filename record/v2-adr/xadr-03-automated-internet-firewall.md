# ~~xadr-03: Automated Internet Firewall 적용 여부~~

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 현재 인터넷 트래픽은 TGW 직접 연결 방화벽과 송신 VPC의 NAT Gateway를 통과합니다. 인터넷 게이트웨이에는 Automated Internet Firewall을 적용하지 않습니다. |
| 검사 동작 | AWS Network Security Manager가 대상 VPC의 인터넷 게이트웨이에 방화벽을 구성합니다. 기능은 공개 프리뷰입니다. |
| 결정할 사항 | 현재 구성을 유지할지, 인터넷 게이트웨이에 monitor 또는 enforce 모드의 검사를 추가할지 결정합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 검사 범위 | 인터넷 게이트웨이에 적용할 VPC와 서브넷의 범위를 정합니다. |
| 연결 유형 | 기존 NAT 주소와 서브넷의 인터넷 연결·격리 조건을 확인합니다. |
| 적용 조건 | 공개 프리뷰 사용 여부와 지정 Provider의 구성 수단을 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 현재 구성 유지 | 인터넷 게이트웨이 방화벽 추가 없음 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | monitor 모드 적용 | 인터넷 게이트웨이 연결 검사·기록, 규칙에 따른 차단 없음 | **미지원** · monitor 모드에 필요한 인터넷 게이트웨이 방화벽 정책 생성 (`aws_networksecuritymanager_policy`의 `firewall_type = "IGW_FIREWALL"`)<br>**지원** · Network Security Manager의 공통 배포 구성 (`aws_networksecuritymanager_deployment`)<br>**미지원** · Automated Internet Firewall 전용 배포 리소스 없음 |
| 3 | enforce 모드 적용 | 인터넷 게이트웨이에 정책의 허용·차단 동작 적용 | **미지원** · enforce 모드에 필요한 인터넷 게이트웨이 방화벽 정책 생성 (`aws_networksecuritymanager_policy`의 `firewall_type = "IGW_FIREWALL"`)<br>**지원** · Network Security Manager의 공통 배포 구성 (`aws_networksecuritymanager_deployment`)<br>**미지원** · Automated Internet Firewall 전용 배포 리소스 없음 |

## 4. Decision Outcome(결정 결과)

| 항목 | 상태 |
| --- | --- |
| 선택 결과 | 미결정 |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 인터넷 게이트웨이 검사 추가 | 현재 VPC 간 통신은 인터넷 게이트웨이를 통과하지 않으므로 기존 VPC 간 검사 경로가 별도로 필요합니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 대상 범위 | 대상 VPC, 서브넷, 지원 가용 영역과 제외 설정을 확인합니다. |
| 인터넷 연결 | flexible 모드가 의도한 격리 조건과 인터넷 송신 동작을 유지하는지 확인합니다. |
| 기존 경로 | 기존 NAT를 유지한 경로를 시험합니다. 기존 NAT를 제거하려면 TGW에서 유입한 트래픽의 NAT 처리와 복귀 경로 검증이 필요합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 현재 구성 유지 | 현재 TGW 검사와 NAT 경로를 유지합니다. | 인터넷 게이트웨이의 추가 검사와 자동 적용 범위를 제공하지 않습니다. | — |
| 2. monitor 모드 적용 | 규칙을 차단에 사용하기 전에 인터넷 게이트웨이의 검사 결과를 확인합니다. | 공개 프리뷰입니다. | 서브넷 연결 유형과 NAT 동작은 monitor·enforce 모드와 별도 설정입니다. |
| 3. enforce 모드 적용 | 대상 인터넷 게이트웨이에서 정책을 적용합니다. AWS가 적용 범위에 새로 포함한 VPC에도 방화벽을 구성합니다. | 차단 규칙이 업무 통신에 영향을 줄 수 있습니다. 공개 프리뷰 확인이 필요합니다. | flexible 모드는 기존 NAT를 통과한 트래픽의 NAT 주소를 유지합니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| VPC 간 검사 | 현재 VPC 간 경로는 인터넷 게이트웨이를 통과하지 않습니다. 따라서 이 기능만으로 현재 VPC 간 검사를 대체할 수 없습니다. |
| flexible 모드 | 인터넷 게이트웨이 경로가 있는 사설 주소의 리소스에 새 인터넷 송신 연결을 제공할 수 있습니다. 서브넷 연결 유형은 별도 결정 대상입니다. |
| 구성 수단 | 정책·적용 범위·배포를 관리할 구성 수단이 필요합니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 현재 인터넷·VPC 간 경로 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/transit_gateway.tf) |
| 현재 NAT 경로 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/egress_vpc.tf) |
| 공개 프리뷰 공지 | [원문](https://aws.amazon.com/about-aws/whats-new/2026/11/network-firewall-automated-internet/) |
| Provider Network Security Manager 리소스 목록 | [원문](https://github.com/hashicorp/terraform-provider-aws/blob/v6.73.0/internal/service/networksecuritymanager/service_package_gen.go#L27-L94) |
| Provider Network Security Manager 배포 | [원문](https://github.com/hashicorp/terraform-provider-aws/blob/v6.73.0/website/docs/r/networksecuritymanager_deployment.html.markdown) |
| Provider Network Security Manager 정책 | [원문](https://github.com/hashicorp/terraform-provider-aws/blob/v6.73.0/website/docs/r/networksecuritymanager_policy.html.markdown#argument-reference) |
| 검사와 NAT 동작 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/internet-gateway-firewall-how-it-works.html) |
| 기존 구성의 연결 영향 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/internet-gateway-firewall-existing-architectures.html) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0001 | [문서](0001-nat-gateway.md) |

