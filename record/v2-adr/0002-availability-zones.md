# ADR-0002: TGW 연결과 Network Firewall의 가용 영역 선택

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 각 Spoke VPC와 송신 VPC가 TGW 연결 서브넷 하나를 사용합니다. 방화벽도 가용 영역 매핑 하나를 사용합니다. |
| 결정할 사항 | 현재 단일 가용 영역 구성을 유지할지, TGW 연결과 방화벽을 여러 가용 영역으로 확장할지 결정합니다. |
| 관리 범위 | 현재 TGW 직접 연결 모델에서는 AWS가 검사 VPC와 내부 인프라를 관리합니다. 운영자는 검사 가용 영역과 TGW 경로를 지정합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 배치 범위 | 워크로드와 TGW 연결, 방화벽을 배치할 가용 영역을 정합니다. |
| 인터넷 송신 | 각 가용 영역에서 사용할 NAT 경로를 정합니다. |
| 비용 | 추가 방화벽 엔드포인트의 가용 영역별 사용료를 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 단일 가용 영역 유지 | 기존 TGW 연결 서브넷과 방화벽의 단일 가용 영역 매핑 유지 | **지원** · TGW 연결에 사용할 서브넷과 방화벽의 가용 영역 하나 지정 (`subnet_ids`, `availability_zone_mapping`) |
| 2 | 여러 가용 영역으로 확장 | 각 VPC의 TGW 연결 서브넷과 방화벽 가용 영역 매핑 추가 | **지원** · TGW 연결에 사용할 서브넷과 기존 방화벽의 가용 영역 매핑 추가 (`subnet_ids`, `availability_zone_mapping`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 1. 단일 가용 영역 유지 |
| 결정 이유 | 현재 설계의 배치 범위를 단일 가용 영역(Single-AZ Deployment)으로 유지합니다. 워크로드, TGW VPC 연결(VPC Attachment), Network Firewall의 가용 영역 매핑(Availability Zone Mapping)을 동일한 가용 영역에 구성하며, 다중 가용 영역(Multi-AZ)으로 확장하는 구성은 이번 결정에 포함하지 않습니다. |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 여러 가용 영역으로 확장 | 각 영역에 TGW 연결 서브넷과 방화벽 엔드포인트를 추가합니다. 워크로드와 NAT 경로도 해당 영역에 맞게 구성합니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 가용 영역 | 워크로드의 영역, TGW 연결 서브넷, 방화벽 매핑이 설계와 일치하는지 확인합니다. |
| 왕복 경로 | 각 영역에서 인터넷 송신·응답과 VPC 간 통신이 방화벽을 통과하는지 확인합니다. |
| 장애 전환 | 워크로드 배치와 재연결을 포함한 장애 전환 시험이 필요합니다. 워크로드 재연결과 각 영역의 송신·복귀 경로가 시험 대상입니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 단일 가용 영역 유지 | 추가 TGW 연결 서브넷과 방화벽 엔드포인트가 필요하지 않습니다. | 다른 가용 영역의 TGW 연결과 방화벽 배치를 제공하지 않습니다. | — |
| 2. 여러 가용 영역으로 확장 | AWS가 지정한 각 영역에 TGW 네트워크 인터페이스와 방화벽 엔드포인트를 생성합니다. | 운영자가 추가 서브넷과 왕복 경로를 구성합니다. 방화벽 엔드포인트 사용료가 증가합니다. | Regional NAT Gateway를 적용해도 TGW 연결과 방화벽의 영역 설정은 자동으로 바뀌지 않습니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| Appliance Mode | 현재 송신 VPC의 TGW 연결은 appliance_mode_support를 enable로 지정합니다. TGW 직접 연결 방화벽의 Appliance Mode는 AWS가 관리합니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 현재 TGW 연결 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/transit_gateway.tf) |
| 현재 방화벽 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| 현재 워크로드 서브넷 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/spoke_vpcs.tf) |
| TGW VPC 연결 조건 | [원문](https://docs.aws.amazon.com/vpc/latest/tgw/tgw-vpc-attachments.html) |
| Provider TGW VPC 연결 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/ec2_transit_gateway_vpc_attachment#argument-reference) |
| Provider 방화벽 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkfirewall_firewall) |
| Provider 방화벽 가용 영역 변경 | [원문](https://github.com/hashicorp/terraform-provider-aws/blob/v6.73.0/internal/service/networkfirewall/firewall.go#L404-L450) |
| TGW 직접 연결 배포 모델 | [원문](https://aws.amazon.com/blogs/networking-and-content-delivery/deployment-models-for-aws-network-firewall-transit-gateway-attachment-and-multiple-vpc-endpoints/) |
| 방화벽 요금 | [원문](https://aws.amazon.com/network-firewall/pricing/) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0001 | [문서](0001-nat-gateway.md) |

