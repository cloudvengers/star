# ADR-0013: 중앙 네트워크 흐름 로그의 수집 범위 선택

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 현재 코드에는 TGW·NAT·VPC 구간의 aws_flow_log 리소스가 없습니다. Network Firewall의 FLOW·ALERT 로그만 수집합니다. |
| 결정할 사항 | 방화벽 외부 구간의 흐름 로그를 추가할지, 어떤 리소스를 수집 대상으로 지정할지 결정합니다. |
| 기존 결정 | ADR-0001은 Regional NAT Gateway 자동 모드를 선택했습니다. 현재 코드는 Zonal NAT를 사용합니다. 로그 수집 대상은 실제 적용한 NAT 유형에 맞춰 지정합니다. |
| 선택 관계 | TGW, Regional NAT, 사용자 VPC의 수집 범위는 함께 선택할 수 있습니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 관측 구간 | TGW 경로 손실, NAT 주소 변환, 사용자 VPC 흐름 중 확인할 대상을 정합니다. |
| 기록 항목 | 분석에 필요한 식별자·주소·포트·시간·방향 필드를 정합니다. |
| 관리 범위 | 수집 대상, 로그 목적지, 전달·조회 권한과 보관 기간을 정합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 현재 방화벽 로그만 유지 | 구간별 흐름 로그 추가 없음 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | TGW·TGW 연결 로그 추가 | TGW 전체 또는 지정한 TGW 연결의 흐름 수집 | **지원** · TGW 전체 또는 특정 TGW 연결의 흐름 로그 생성 (`aws_flow_log`의 `transit_gateway_id`, `transit_gateway_attachment_id`) |
| 3 | Regional NAT 로그 추가 | Regional NAT 전환 후 해당 NAT의 구간별 흐름 수집 | **지원** · Regional NAT Gateway의 흐름 로그 생성 (`aws_flow_log`의 `regional_nat_gateway_id`) |
| 4 | 사용자 VPC·서브넷·ENI 로그 추가 | 필요한 사용자 소유 리소스를 수집 대상으로 지정 | **지원** · VPC·서브넷·네트워크 인터페이스 중 하나의 흐름 로그 생성 (`aws_flow_log`의 `vpc_id`, `subnet_id`, `eni_id`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 2. TGW·TGW 연결 로그 추가 + 3. Regional NAT 로그 추가 + 4. 사용자 VPC·서브넷·ENI 로그 추가 |
| 결정 이유 | TGW 흐름 로그에서 연결별 통신과 경로 부재 또는 Blackhole 경로로 인한 패킷 손실을 확인합니다. ADR-0001에 따라 Regional NAT Gateway로 전환한 뒤, 동일한 NAT ID의 내부·외부 구간 기록을 대조해 주소 변환 전후의 흐름을 확인합니다. 필요한 사용자 VPC·서브넷·ENI의 흐름 로그에서는 트래픽의 수락·거부 기록을 확인합니다. 운영자는 이 기록을 기존 Network Firewall 로그와 대조해 통신 문제의 조사 구간을 좁힐 수 있습니다. [AWS TGW 흐름 로그](https://aws.amazon.com/blogs/networking-and-content-delivery/introducing-vpc-flow-logs-for-aws-transit-gateway/) · [AWS Regional NAT 로그 예시](https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs-records-examples.html) · [AWS VPC 흐름 로그](https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs.html) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 흐름 로그 추가 | 운영자가 대상별 로그 필드와 목적지·권한을 구성합니다. 방화벽 규칙 결과와 구간별 기록을 대조할 수 있습니다. |
| TGW 직접 연결 방화벽 관측 | AWS가 관리하는 내부 ENI의 VPC Flow Logs는 수집할 수 없습니다. 해당 구간은 TGW 로그와 Network Firewall 로그로 관측합니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| TGW 설정 | TGW 대상의 max_aggregation_interval이 60초이며 traffic_type을 지정하지 않았는지 확인합니다. |
| NAT 식별·주소 | resource-id와 주소 필드를 확인합니다. 같은 NAT ID의 내부·외부 구간 레코드를 대조합니다. |
| 구간 대조 | 시간 범위·방향·주소·포트·프로토콜을 대조합니다. 집계·기록 누락·NAT 변경으로 불일치하는 경우를 구분합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 현재 방화벽 로그만 유지 | 구간별 로그의 수집·저장 구성을 추가하지 않습니다. | TGW 경로 손실과 NAT 구간별 흐름을 해당 로그로 확인하지 못합니다. | 방화벽 규칙 관련 로그는 유지합니다. |
| 2. TGW·TGW 연결 로그 추가 | 연결별 흐름과 경로 부재·Blackhole 손실을 확인합니다. | 운영자가 수집 범위·목적지·권한을 관리합니다. | 60초는 최대 집계 시간이며 전달 시간과 다릅니다. |
| 3. Regional NAT 로그 추가 | NAT ID와 구간별 주소를 대조할 수 있습니다. | 로그 필드와 내부·외부 구간의 대조가 필요합니다. | 현재 Zonal NAT의 ENI 조회 방식과 구분합니다. |
| 4. 사용자 VPC·서브넷·ENI 로그 추가 | 사용자 소유 리소스의 IP 흐름을 확인합니다. | 수집 범위와 트래픽 유형을 리소스별로 관리합니다. | 수락·거부 정보만으로 방화벽의 애플리케이션 규칙 결과를 판정할 수는 없습니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 트래픽 유형 | Regional NAT와 사용자 VPC·서브넷·ENI는 traffic_type을 지정합니다. TGW 대상에는 이 인수를 지정하지 않습니다. |
| TGW 손실 필드 | packets-lost-no-route와 packets-lost-blackhole은 각각 경로 부재와 Blackhole 경로의 패킷 손실을 기록합니다. |
| Regional NAT 필드 | log_format에 resource-id와 필요한 srcaddr·dstaddr·pkt-srcaddr·pkt-dstaddr를 포함합니다. 한 레코드의 필드 차이만으로 주소 변환을 판정하지 않습니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 TGW | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/transit_gateway.tf) |
| 현재 NAT | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/egress_vpc.tf) |
| Provider 흐름 로그 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/flow_log) |
| TGW 기록·제약 | [원문](https://docs.aws.amazon.com/vpc/latest/tgw/tgw-flow-logs.html) |
| TGW API 조건 | [원문](https://docs.aws.amazon.com/vpc/latest/tgw/flow-logs-api-cli.html) |
| NAT 기록 예 | [원문](https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs-records-examples.html) |
| 내부 ENI 관측 제한 | [원문](https://aws.amazon.com/blogs/networking-and-content-delivery/deployment-models-for-aws-network-firewall-transit-gateway-attachment-and-multiple-vpc-endpoints/) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0001 | [문서](0001-nat-gateway.md) |
| ADR-0003 | [문서](0003-transit-gateway-routing.md) |
| ADR-0010 | [문서](0010-firewall-log-retention-and-types.md) |

