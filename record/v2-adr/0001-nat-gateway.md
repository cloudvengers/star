# ADR-0001: NAT Gateway 방식 선택

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 단일 가용 영역의 Zonal NAT Gateway가 퍼블릭 서브넷과 Elastic IP를 사용합니다. |
| 결정할 사항 | 현재 방식을 유지할지, Regional NAT Gateway의 자동 모드 또는 수동 모드로 전환할지 결정합니다. |
| 공통 조건 | 운영자는 송신 VPC, 인터넷 게이트웨이, TGW 연결과 TGW 복귀 경로를 구성합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 공인 IP | 개별 Elastic IP를 지정할 필요가 있는지 확인합니다. |
| 가용 영역 | AWS의 자동 확장과 운영자의 직접 지정 중 관리 방식을 정합니다. |
| 전환 영향 | 공인 IP 변경과 기존 연결 중단을 허용할 수 있는지 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | Zonal NAT Gateway 유지 | 기존 NAT Gateway와 퍼블릭 서브넷 유지 | **지원** · Zonal NAT Gateway 구성 (`aws_nat_gateway`의 `availability_mode = "zonal"`) |
| 2 | Regional NAT Gateway 자동 모드 | AWS의 공인 IPv4 할당과 송신 VPC의 네트워크 인터페이스가 있는 가용 영역으로 자동 확장 | **지원** · Regional NAT Gateway 자동 모드 구성 (`availability_mode = "regional"`, `availability_zone_address` 생략), 배치할 VPC 지정 및 복귀 경로에 사용할 NAT 라우팅 테이블 ID 출력 (`vpc_id`, `route_table_id`) |
| 3 | Regional NAT Gateway 수동 모드 | 운영자의 가용 영역별 Elastic IP와 NAT 배치 영역 지정 | **지원** · Regional NAT Gateway 수동 모드 구성 (`availability_mode = "regional"`, `availability_zone_address`로 가용 영역별 Elastic IP 지정), 배치할 VPC 지정 및 복귀 경로에 사용할 NAT 라우팅 테이블 ID 출력 (`vpc_id`, `route_table_id`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 2. Regional NAT Gateway 자동 모드 |
| 결정 이유 | 공인 IPv4 주소 할당과 NAT의 가용 영역 확장·축소 관리를 AWS에 위임하는 자동 모드(Automatic mode)를 사용합니다. Regional NAT Gateway를 송신 VPC 단위로 구성하여, 가용 영역별 Zonal NAT Gateway와 NAT 전용 퍼블릭 서브넷을 개별 구성하는 사용자 관리 범위를 줄입니다. |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| Regional NAT Gateway 전환 | NAT Gateway 교체와 송신·복귀 경로 변경이 필요합니다. 경로를 전환하면 기존 연결이 초기화됩니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 복귀 경로 | 새 NAT 라우팅 테이블에 현재 Spoke 주소의 TGW 복귀 경로가 있는지 확인합니다. |
| 참조 변경 | 기존 퍼블릭 라우팅 테이블을 제거하면 egress_public_route_table_id 출력과 사용처를 확인합니다. |
| 통신 | VPC 간 통신, 인터넷 송신·응답, 외부 시스템의 공인 IP 허용 목록을 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. Zonal NAT Gateway 유지 | 현재 공인 IP와 경로를 유지합니다. | 가용 영역을 추가할 때 운영자가 NAT Gateway와 관련 서브넷·경로를 추가합니다. | — |
| 2. Regional NAT Gateway 자동 모드 | NAT 전용 퍼블릭 서브넷이 필요하지 않습니다. AWS가 IP 할당과 가용 영역 확장을 관리합니다. | 새 가용 영역으로 확장하는 데 최대 60분이 걸릴 수 있습니다. 전환 시 공인 IP가 바뀌고 기존 연결이 초기화됩니다. | 운영자는 AWS가 생성한 NAT 라우팅 테이블에 TGW 복귀 경로를 설정합니다. |
| 3. Regional NAT Gateway 수동 모드 | NAT 전용 퍼블릭 서브넷이 필요하지 않습니다. 운영자가 사용할 Elastic IP를 지정합니다. | 운영자가 가용 영역 확장을 관리합니다. 기존 IP를 재사용하는 전환에는 기존 NAT 삭제와 통신 중단이 필요합니다. | Provider 6.73.0에서 자동 모드와 수동 모드를 변경하면 NAT를 재생성합니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 서비스 제약 | Regional NAT Gateway는 Private NAT를 지원하지 않습니다. |
| NAT 배치 모드 변경 | availability_mode를 변경하면 NAT Gateway를 재생성합니다. |
| 리전·가용 영역 | AWS 출시 공지는 중국과 GovCloud를 제외한 상용 리전을 지원 범위로 명시합니다. Regional NAT Gateway는 제약이 있는 가용 영역을 지원하지 않습니다. |
| IPAM 정책 | 자동 모드에서도 IPAM 정책으로 공인 IP 할당 풀을 정할 수 있습니다. |
| 요금 | NAT Gateway와 공인 IPv4 사용량에 따라 요금이 발생합니다. Network Firewall의 NAT 요금 면제는 같은 계정·리전·경로 등의 조건을 적용합니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 현재 NAT와 경로 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/egress_vpc.tf) |
| 현재 출력 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/outputs.tf) |
| Regional NAT Gateway 동작과 전환 | [원문](https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateways-regional.html) |
| Regional NAT Gateway 출시 리전 | [원문](https://aws.amazon.com/about-aws/whats-new/2025/11/aws-nat-gateway-regional-availability/) |
| Provider NAT Gateway | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/nat_gateway) |
| NAT 배치 모드 변경 시 재생성 | [원문](https://github.com/hashicorp/terraform-provider-aws/blob/v6.73.0/internal/service/ec2/vpc_nat_gateway.go#L72-L85) |
| IPAM 할당 정책 | [원문](https://docs.aws.amazon.com/vpc/latest/ipam/define-public-ipv4-allocation-strategy-with-ipam-policies.html) |
| Network Firewall 요금 면제 | [원문](https://aws.amazon.com/network-firewall/pricing/) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0002 | [문서](0002-availability-zones.md) |

