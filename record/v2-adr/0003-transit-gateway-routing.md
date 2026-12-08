# ADR-0003: Transit Gateway의 경로 선택 방식

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | TGW는 Spoke, Inspection, Egress 라우팅 테이블을 사용합니다. Spoke VPC 주소는 Inspection 테이블에만 전파합니다. |
| 현재 검사 경로 | Spoke와 Egress 테이블의 기본 경로는 방화벽 연결을 가리킵니다. Inspection 테이블의 기본 경로는 송신 VPC 연결을 가리킵니다. |
| 결정할 사항 | 목적지 주소 기준을 유지할지, 특정 TGW 연결에 정책 기반 라우팅(PBR)을 적용할지 결정합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 구분 조건 | 같은 목적지에 대해서도 출발지·포트·프로토콜별 경로 구분이 필요한지 확인합니다. |
| 검사 범위 | 선택한 테이블이 필요한 트래픽을 방화벽으로 전달하는지 확인합니다. |
| 패킷 처리 | 일치하지 않는 트래픽과 분할 패킷의 처리 방식을 정합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 목적지 기반 라우팅 유지 | 일반 TGW 라우팅 테이블 연결 유지와 목적지 주소 기준 경로 선택 | **지원** · 일반 TGW 라우팅 테이블에 연결 추가 및 경로 전파 설정 |
| 2 | 정책 기반 라우팅 적용 | 정책 테이블 연결과 첫 일치 규칙에 따른 라우팅 테이블 선택 | **지원** · 정책 테이블 생성·연결, 규칙에 일치하는 트래픽의 라우팅 테이블 지정 (`target_route_table_id`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 1. 목적지 기반 라우팅 유지 |
| 결정 이유 | 현재 구성은 VPC 간 통신과 인터넷 송신·응답을 중앙 검사 경로(Centralized Inspection)로 전달합니다. 출발지·포트·프로토콜을 기준으로 통신 경로를 나누는 정책 기반 라우팅(Policy-Based Routing, PBR)은 적용 범위에 포함하지 않으므로, 목적지 기반 라우팅(Destination-Based Routing)과 기존 TGW 경로 구성을 유지합니다. |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 정책 기반 라우팅 적용 | 일치 규칙이 지정한 테이블로 트래픽을 전달합니다. 검사 경로가 없는 테이블을 지정하면 방화벽을 우회할 수 있습니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 목적지 경로 | Spoke, Inspection, Egress 라우팅 테이블에서 목적지 주소에 따라 선택하는 경로가 설계와 일치하는지 확인합니다. |
| 왕복 검사 | 정방향과 역방향이 필요한 방화벽 검사를 통과하는지 확인합니다. |
| 전파 | Spoke 또는 Egress 테이블에 더 구체적인 Spoke 경로를 전파하여 검사 경로를 우회하지 않는지 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 목적지 기반 라우팅 유지 | 현재의 라우팅 테이블 연결과 검사 경로를 유지합니다. | 동일한 목적지에 대해 출발지나 포트만으로 다른 테이블을 선택하지 않습니다. | 운영자가 경로 연결과 전파를 관리합니다. |
| 2. 정책 기반 라우팅 적용 | 출발지·목적지 IP, 포트와 프로토콜을 조합하여 라우팅 테이블을 선택합니다. | 일치 규칙이 없으면 TGW가 트래픽을 드롭합니다. 포트·프로토콜 조건은 분할 패킷에 적용되지 않을 수 있습니다. | 동일 연결에는 정책 테이블과 일반 라우팅 테이블을 동시에 연결할 수 없습니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 자동화 범위 | 방화벽의 network function attachment는 경로 전파를 지원하지 않습니다. 운영자는 방화벽 방향 정적 경로를 구성합니다. |
| 경로 전파 | Spoke 경로를 Spoke 또는 Egress 테이블로 전파하면 방화벽 방향 기본 경로보다 우선할 수 있습니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 현재 TGW 테이블과 경로 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/transit_gateway.tf) |
| PBR 평가와 제약 | [원문](https://aws.amazon.com/blogs/networking-and-content-delivery/introducing-policy-based-routing-for-aws-transit-gateway/) |
| 방화벽 연결의 정적 경로 | [원문](https://docs.aws.amazon.com/vpc/latest/tgw/route-traffic-nf-attachment.html) |
| Provider 일반 테이블 연결 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/ec2_transit_gateway_route_table_association) |
| Provider 경로 전파 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/ec2_transit_gateway_route_table_propagation) |
| Provider 정책 테이블 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/ec2_transit_gateway_policy_table) |
| Provider 정책 테이블 연결 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/ec2_transit_gateway_policy_table_association) |
| Provider 정책 규칙 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/ec2_transit_gateway_policy_table_entry) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0004 | [문서](0004-cloud-wan-service-insertion.md) |

