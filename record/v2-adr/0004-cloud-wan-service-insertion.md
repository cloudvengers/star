# ADR-0004: Cloud WAN Service Insertion 적용 여부

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 현재 코드는 단일 리전의 Transit Gateway에서 중앙 검사 경로를 구성합니다. |
| 결정할 사항 | 현재 TGW 구성을 유지할지, Cloud WAN의 세그먼트 정책으로 중앙 검사 경로를 구성할지 결정합니다. |
| 변경 범위 | Cloud WAN 적용에는 Core Network, 세그먼트, Network Function Group과 실제 검사 연결이 필요합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 네트워크 범위 | 검사 경로를 적용할 리전과 세그먼트를 정합니다. |
| 트래픽 방향 | 연결 사이의 통신과 인터넷·온프레미스 방향 통신을 구분합니다. |
| 전환 범위 | 기존 TGW 연결과 경로의 전환 또는 연동 범위를 정합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 현재 TGW 구성 유지 | 기존 TGW 라우팅 테이블과 방화벽 직접 연결 유지 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | Cloud WAN Service Insertion 구성 | Core Network 정책의 `send-via` 또는 `send-to`로 검사 경로 지정 | **지원** · 검사 경로를 지정한 Core Network 정책 JSON 생성 및 적용 (`aws_networkmanager_core_network_policy_document`, `aws_networkmanager_core_network_policy_attachment`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 1. 현재 TGW 구성 유지 |
| 결정 이유 | 현재 설계 범위는 동일 리전 내 VPC 간 트래픽 검사(East-West Traffic Inspection)와 중앙 집중식 인터넷 송신(Centralized Internet Egress)입니다. 리전 간 통신(Cross-Region Traffic)은 설계 범위에 포함하지 않으므로, 현재 TGW 기반 중앙 검사 구조와 Network Firewall 직접 연결을 유지합니다. |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| Cloud WAN Service Insertion 적용 | 대상 연결과 검사 경로를 Core Network 정책에 맞게 구성합니다. 정책 변경은 새 버전을 LIVE로 적용합니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 검사 연결 | Network Firewall이 기존 TGW에 직접 연결되어 있는지 확인합니다. |
| TGW 라우팅 | TGW 라우팅 테이블의 연결과 경로 전파가 중앙 검사 설계와 일치하는지 확인합니다. |
| 왕복 검사 | 동일 리전의 VPC 간 통신과 인터넷 송신에서 정방향과 역방향 트래픽이 모두 방화벽을 통과하는지 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 현재 TGW 구성 유지 | 기존 연결과 경로를 유지하며 Core Network를 추가하지 않습니다. | 현재 코드에는 여러 리전의 세그먼트 기반 검사 경로를 관리하는 구성이 없습니다. | TGW의 경로 변경은 운영자가 관리합니다. |
| 2. Cloud WAN Service Insertion 구성 | 세그먼트 정책으로 지정한 통신을 검사 연결에 전달합니다. | Core Network와 검사 연결을 구성해야 합니다. dual-hop은 관련 세그먼트의 모든 리전에 검사 연결이 필요합니다. | send-via는 연결 사이의 통신에 사용합니다. send-to는 인터넷·온프레미스 방향 통신에 사용합니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 정책 배포 동작 | policy_document를 변경하면 새 버전을 LATEST와 LIVE로 적용합니다. |
| send-via 검사 방식 | single-hop은 하나의 중간 검사 연결을 통과합니다. dual-hop은 출발지와 목적지 Core Network Edge의 검사 연결을 통과합니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 현재 중앙 경로 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/transit_gateway.tf) |
| Service Insertion 동작 | [원문](https://docs.aws.amazon.com/networkmanager/latest/APIReference/API_ServiceInsertionAction.html) |
| Service Insertion 정책 예시 | [원문](https://docs.aws.amazon.com/network-manager/latest/cloudwan/cloudwan-policy-examples-service-insertion.html) |
| Provider 정책 문서 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/data-sources/networkmanager_core_network_policy_document) |
| Provider 정책 적용 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkmanager_core_network_policy_attachment) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0003 | [문서](0003-transit-gateway-routing.md) |

### 6.1. Cloud WAN 적용 시 검토 아키텍처

이 자료는 채택하지 않은 선택안 2의 검토 구성도입니다. 4번 결정 결과에서는 선택안 1인 현재 TGW 구성 유지를 선택했습니다. 아래 구성은 공식 문서의 지원 기능을 조합한 검토 설계이며, 배포하거나 실제 통신을 시험한 결과가 아닙니다.

기존 TGW 직접 연결 방화벽과 AWS 관리 검사 VPC를 유지하는 연동 모델을 도식화했습니다. Spoke A·B의 연결은 Cloud WAN으로 옮기고, Cloud WAN에서 검사할 트래픽을 기존 TGW의 방화벽으로 전달하는 구조입니다. Cloud WAN에 사용자 관리 검사 VPC를 새로 만드는 모델은 이 도식의 대상이 아닙니다.

![Cloud WAN과 기존 TGW 직접 연결 방화벽을 연동하는 검토 아키텍처](diagrams/0004-cloud-wan-tgw-review.png)

| 자료 | 참조 |
| --- | --- |
| 기존 아키텍처 | [TGW 직접 연결 구성도](../v1/transit_gateway_attached_firewall/tgw-native-attach-full.png) |
| 검토 아키텍처 PNG | [이미지](diagrams/0004-cloud-wan-tgw-review.png) |
| Diagram-as-Code 원본 | [YAML](diagrams/0004-cloud-wan-tgw-review.yaml) |
| 작성 도구 | 연결된 AWS Diagram-as-Code MCP의 generateDiagram |
| 도식 표기 | 실선은 네트워크 연결과 통신 방향, 점선은 TGW 라우팅 테이블과 Cloud WAN 연결의 대응 관계입니다. 세그먼트와 NFG는 논리적인 정책 그룹입니다. |

#### 6.1.1. 구성 범위

| 구성 요소 | 검토 설계 |
| --- | --- |
| 리전·가용 영역 | 현재 코드의 기본 리전인 us-east-1을 사용합니다. 워크로드·VPC 연결 서브넷·방화벽은 ADR-0002의 단일 가용 영역 결정을 반영합니다. Cloud WAN Core Network Edge와 TGW 자체는 특정 서브넷에 배치하는 리소스가 아닙니다. |
| Spoke A·B | 기존 VPC와 워크로드를 유지합니다. VPC CIDR은 각각 10.1.0.0/16, 10.2.0.0/16입니다. 워크로드 서브넷 CIDR은 현재 코드의 10.1.1.0/24, 10.2.1.0/24를 사용합니다. |
| Spoke 연결 | 각 Spoke에 Cloud WAN VPC attachment를 구성하고, 워크로드 서브넷의 기본 경로를 Cloud WAN Core Network로 변경하는 모델입니다. 전환 후 Spoke의 기존 TGW 연결을 통신 경로로 사용하지 않습니다. |
| Cloud WAN | Core Network와 해당 리전의 Core Network Edge를 추가합니다. 두 Spoke 연결을 Production 세그먼트에 포함합니다. Production은 같은 통신 정책을 적용할 VPC 연결의 그룹입니다. |
| 검사 연결 그룹 | Inspection NFG(Network Function Group)를 구성합니다. 이 그룹에는 방화벽 자체 대신 방화벽으로 가는 TGW 라우팅 테이블 연결을 포함합니다. |
| Cloud WAN–TGW 연동 | 같은 리전에서 Core Network와 기존 TGW를 피어링합니다. TGW의 검사 전 라우팅 테이블을 Cloud WAN의 TGW route table attachment로 연결하고 Inspection NFG에 포함하는 모델입니다. |
| Network Firewall | 기존 TGW 직접 연결과 AWS 관리 검사 VPC를 유지합니다. Cloud WAN이 AWS 관리 검사 VPC에 직접 VPC attachment를 만드는 구조가 아닙니다. |
| 송신 VPC | 기존 100.64.0.0/16 VPC와 TGW 연결을 유지합니다. NAT는 ADR-0001에서 결정한 Regional NAT Gateway 자동 모드를 도식에 반영했습니다. 현재 예제 코드에 남아 있는 Zonal NAT를 그대로 표시한 것은 아닙니다. |
| TGW 경로 선택 | ADR-0003의 목적지 기반 라우팅 결정을 반영합니다. 출발지·포트·프로토콜별 사용자 PBR 규칙은 추가하지 않습니다. |

#### 6.1.2. 검사 정책과 통신 경로

| 정책 | 검토 설계 |
| --- | --- |
| Production 연결 간 검사 | Production에 isolate-attachments를 설정하고, 같은 세그먼트의 Spoke 간 통신에 send-via와 single-hop을 적용합니다. 트래픽은 Inspection NFG의 검사 연결을 한 번 경유한 후 Cloud WAN으로 돌아옵니다. |
| 인터넷 방향 검사 | Production에 send-to를 적용하여 인터넷 방향 트래픽을 Inspection NFG로 전달합니다. TGW에서 방화벽 검사를 마친 트래픽은 송신 VPC의 NAT와 인터넷 게이트웨이를 거칩니다. |
| NFG 연결 조건 | 실제 TGW route table attachment가 Inspection NFG에 연결되어 있어야 합니다. 정책만 만들고 실제 검사 연결이 없으면 해당 통신을 전달할 수 없습니다. |

| 통신 | 검토 설계의 목표 경로 |
| --- | --- |
| Spoke A → Spoke B | Spoke A → Cloud WAN Production → Inspection NFG·TGW 피어링 → TGW 검사 전 경로 → Network Firewall → TGW 검사 후 경로 → Cloud WAN → Spoke B |
| Spoke → 인터넷 | Spoke → Cloud WAN Production → Inspection NFG·TGW 피어링 → TGW → Network Firewall → TGW → 송신 VPC → Regional NAT → 인터넷 게이트웨이 → 인터넷 |
| 인터넷 응답 → Spoke | 인터넷 → 인터넷 게이트웨이 → Regional NAT → 송신 VPC의 TGW 연결 → Network Firewall → TGW 검사 후 경로 → Cloud WAN → 원래 Spoke |

| 경로 구성 지점 | 필요한 목적지와 다음 경로 |
| --- | --- |
| Spoke 워크로드 서브넷 | 기본 경로를 Cloud WAN Core Network로 지정합니다. |
| Cloud WAN 검사 연결 | TGW 피어링과 연결한 라우팅 테이블에서 NFG에 필요한 기본 경로를 제공해야 합니다. |
| TGW 검사 전 테이블 | Cloud WAN에서 들어온 트래픽을 방화벽 연결로 전달합니다. 더 구체적인 Spoke 직행 경로가 기본 검사 경로를 우회하지 않도록 정적 경로와 전파를 구분해야 합니다. |
| TGW 검사 후 테이블 | Spoke CIDR은 Cloud WAN 피어링 방향으로, 인터넷 목적지는 송신 VPC 연결로 전달합니다. |
| 송신 VPC의 TGW 서브넷 | 인터넷 방향 기본 경로를 Regional NAT로 지정합니다. |
| Regional NAT 라우팅 테이블 | 인터넷 기본 경로는 인터넷 게이트웨이로, Spoke CIDR의 복귀 경로는 TGW로 지정합니다. |
| TGW의 송신 VPC 유입 테이블 | NAT를 거쳐 돌아온 응답을 방화벽 연결로 전달합니다. 검사 후에는 Cloud WAN을 통해 원래 Spoke로 돌아갑니다. |

#### 6.1.3. 관리 범위와 확인 조건

| 항목 | 내용 |
| --- | --- |
| AWS 관리 범위 | Cloud WAN은 적용한 정책에 따라 코어 네트워크의 검사 경로를 구성합니다. 기존 TGW 직접 연결 방화벽의 검사 VPC·서브넷·내부 인프라는 계속 AWS가 관리합니다. |
| 사용자 관리 범위 | 세그먼트·NFG·연결 정책, TGW 검사 전후 경로, Spoke의 VPC 경로, NAT 복귀 경로와 방화벽 규칙을 관리합니다. Cloud WAN 추가로 TGW 경로 관리가 모두 없어지는 모델은 아닙니다. |
| 세부 경로 확인 | TGW–Cloud WAN 피어링의 경로 교환, 검사 전후 테이블 연결, Spoke CIDR의 왕복 경로와 검사 우회 방지는 구현 시 확인할 항목입니다. 이 도식은 이 조건을 충족해야 하는 연결 관계와 목표 경로를 나타냅니다. |
| 가용성 | 단일 가용 영역의 워크로드·연결·방화벽 구성이므로 Cloud WAN 추가만으로 해당 영역의 장애에 대응하는 서비스 구성이 완성되지는 않습니다. |
| 비용 | Cloud WAN과 기존 TGW를 함께 사용하는 모델입니다. Cloud WAN의 리전별 연결 지점·연결·데이터 처리 비용과 기존 TGW·방화벽·NAT 비용을 함께 산정해야 합니다. |
| 기록 상태 | 4번 결정 결과는 1. 현재 TGW 구성 유지입니다. 이 자료는 채택하지 않은 Cloud WAN 구성의 검토 기록으로 보관합니다. |

| 검토 근거 | 확인한 내용 |
| --- | --- |
| [AWS Cloud WAN Service Insertion](https://docs.aws.amazon.com/network-manager/latest/cloudwan/cloudwan-policy-service-insertion.html) | send-via·send-to, NFG의 TGW 라우팅 테이블 연결 지원, 같은 세그먼트의 격리 조건과 빈 NFG의 통신 차단 |
| [Cloud WAN TGW 라우팅 테이블 연결](https://docs.aws.amazon.com/network-manager/latest/cloudwan/cloudwan-tgw-attachment.html) | TGW 라우팅 테이블을 Core Network의 연결 유형으로 사용 |
| [Cloud WAN Service Insertion 구성 조건](https://aws.amazon.com/blogs/networking-and-content-delivery/simplify-global-security-inspection-with-aws-cloud-wan-service-insertion/) | TGW 피어링 등 동적 연결을 NFG에 사용할 때의 기본 경로 조건 |
| [TGW Network Function 연결](https://docs.aws.amazon.com/vpc/latest/tgw/tgw-nf-fw.html) | TGW 직접 연결 방화벽의 AWS 관리 인프라와 방화벽 방향 정적 경로 |
| [Regional NAT Gateway](https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateways-regional.html) | 자동 모드와 NAT 라우팅 테이블의 TGW 경로 지원 |


