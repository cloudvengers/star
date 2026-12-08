# ADR-0009: 중앙 SSM 엔드포인트와 Route 53 Profiles 적용 여부

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 각 Spoke에 ssm·ssmmessages 인터페이스 엔드포인트가 하나씩 있습니다. Spoke당 2개이며 두 Spoke의 전체 엔드포인트는 4개입니다. |
| 결정할 사항 | Spoke별 엔드포인트를 유지할지, 중앙 엔드포인트와 Route 53 Profiles를 사용할지 결정합니다. |
| 기존 결정 | ADR-0002의 단일 가용 영역과 ADR-0004의 TGW 중앙 검사 구성을 유지합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 배치 위치 | 중앙 엔드포인트를 기존 Spoke 또는 별도 공유 서비스 VPC에 배치할 필요가 있는지 확인합니다. |
| DNS | 로컬 DNS 설정과 Profile의 우선순위, 전환 후 사용할 엔드포인트를 확인합니다. |
| 접근 경로 | 각 Spoke의 접근 허용과 왕복 경로, 중앙 엔드포인트 장애의 영향을 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | Spoke별 엔드포인트 유지 | 각 Spoke에서 같은 VPC의 엔드포인트 사용 | **지원** · 각 Spoke에서 Interface VPC 엔드포인트 생성 및 프라이빗 DNS 활성화 (`aws_vpc_endpoint`, `private_dns_enabled`) |
| 2 | 기존 Spoke에서 중앙 엔드포인트 공유 | 기존 Spoke에 서비스별 엔드포인트 배치 및 다른 Spoke에 Profile 연결 | **지원** · 기존 Spoke에서 Interface VPC 엔드포인트 생성 및 프라이빗 DNS 활성화 (`aws_vpc_endpoint`, `private_dns_enabled`)<br>**지원** · Route 53 Profile 생성 및 Profile에 소비 VPC와 중앙 엔드포인트 연결 (`aws_route53profiles_profile`, `aws_route53profiles_association`, `aws_route53profiles_resource_association`) |
| 3 | 공유 서비스 VPC에서 중앙 엔드포인트 공유 | 공유 서비스 VPC에 엔드포인트 배치 및 TGW 연결·Profile 구성 | **지원** · 공유 서비스 VPC에서 Interface VPC 엔드포인트 생성 및 프라이빗 DNS 활성화 (`aws_vpc_endpoint`, `private_dns_enabled`)<br>**지원** · Route 53 Profile 생성 및 Profile에 소비 VPC와 중앙 엔드포인트 연결 (`aws_route53profiles_profile`, `aws_route53profiles_association`, `aws_route53profiles_resource_association`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 3. 공유 서비스 VPC에서 중앙 엔드포인트 공유 |
| 결정 이유 | 두 Spoke의 SSM 요청과 응답을 기존 TGW에 직접 연결한 Network Firewall을 거치도록 라우팅합니다. 두 Spoke에 같은 방화벽 정책을 적용해 SSM 연결을 중앙에서 기록하고, 적용한 규칙에 따라 허용하거나 차단할 수 있습니다. 공유 서비스 VPC에서 SSM 인터페이스 엔드포인트와 접근 설정을 관리합니다. Route 53 Profile을 통해 중앙 엔드포인트의 프라이빗 DNS를 두 Spoke에 제공해 엔드포인트와 DNS 설정의 중복을 줄입니다. [AWS TGW 연결 방화벽 문서](https://docs.aws.amazon.com/network-firewall/latest/developerguide/tgw-firewall.html) · [AWS Route 53 Profile과 엔드포인트 통합 가이드](https://aws.amazon.com/blogs/networking-and-content-delivery/streamlining-multi-vpc-dns-management-with-amazon-route-53-profiles-and-interface-vpc-endpoint-integration/) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 중앙 엔드포인트 적용 | 다른 VPC의 접근에는 TGW 왕복 경로와 접근 허용이 필요합니다. 중앙 엔드포인트 장애는 연결한 Spoke의 SSM 접근에 함께 영향을 줄 수 있습니다. |
| DNS 전환 | 로컬 설정과 Profile의 DNS 이름이 같으면 로컬 설정이 우선합니다. Profile 연결만으로 중앙 엔드포인트 사용을 시작하지는 않습니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| DNS 응답 | 각 Spoke의 DNS 조회가 서비스 이름에 대해 의도한 중앙 엔드포인트 주소를 반환하는지 확인합니다. |
| 왕복 통신 | 각 Spoke의 SSM 접근과 응답 경로를 확인합니다. 방화벽을 지나는 경로에서는 규칙의 허용 여부도 확인합니다. |
| 장애 영향 | 중앙 엔드포인트를 사용할 수 없을 때 영향을 받는 Spoke와 복구 절차를 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. Spoke별 엔드포인트 유지 | 현재 DNS와 VPC 내부 접근 경로를 유지합니다. | 각 Spoke에 서비스별 엔드포인트를 관리합니다. | 현재 접근은 중앙 방화벽을 지나지 않습니다. |
| 2. 기존 Spoke에서 중앙 엔드포인트 공유 | 별도 VPC 없이 서비스별 엔드포인트를 공유합니다. | 다른 Spoke의 접근이 중앙 엔드포인트와 VPC 간 경로에 의존합니다. | 다른 Spoke의 통신이 TGW 방화벽을 지나는 구성이 가능합니다. |
| 3. 공유 서비스 VPC에서 중앙 엔드포인트 공유 | 엔드포인트를 별도 VPC에 모아 공유합니다. | VPC·서브넷·TGW 연결과 왕복 경로를 추가로 관리합니다. | 서비스별 PHZ와 별칭 레코드를 별도로 만들 필요는 없습니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| DNS 연결 | Profile에 VPC와 엔드포인트 ARN을 연결하면 연결한 VPC가 중앙 엔드포인트의 AWS 관리 PHZ를 사용합니다. |
| 배치 범위 | 단일 가용 영역에서 서비스별 엔드포인트 하나를 여러 Spoke가 공유할 수 있습니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 엔드포인트 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/vpc_endpoints.tf) |
| 중앙 접근 경로 | [원문](https://docs.aws.amazon.com/reference-architecture-diagrams/latest/centralizing-vpc-endpoints-tgw/centralizing-vpc-endpoint-access.html) |
| Profile과 엔드포인트 통합 | [원문](https://aws.amazon.com/blogs/networking-and-content-delivery/streamlining-multi-vpc-dns-management-with-amazon-route-53-profiles-and-interface-vpc-endpoint-integration/) |
| DNS 우선순위 | [원문](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/profiles.html) |
| Provider Interface VPC 엔드포인트 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/vpc_endpoint) |
| Provider Profile | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/route53profiles_profile) |
| 엔드포인트 ARN 연결 API | [원문](https://docs.aws.amazon.com/Route53/latest/APIReference/API_route53profiles_AssociateResourceToProfile.html) |
| Provider VPC 연결 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/route53profiles_association) |
| Provider 리소스 연결 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/route53profiles_resource_association) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0002 | [문서](0002-availability-zones.md) |
| ADR-0004 | [문서](0004-cloud-wan-service-insertion.md) |

### 6.1. 선택안 3의 검토 아키텍처

현재 TGW 직접 연결 방화벽 구성에 공유 서비스 VPC를 추가하는 검토안입니다. Spoke A·B와 TGW, AWS 관리 검사 VPC, Zonal NAT Gateway를 사용하는 Egress VPC는 기준 구성도를 따릅니다. 구성도는 단일 가용 영역 `us-east-1a`에 배치하는 모델을 나타냅니다.

![공유 서비스 VPC의 SSM 엔드포인트를 기존 TGW와 Network Firewall을 통해 사용하는 선택안 3의 검토 아키텍처](diagrams/0012-shared-ssm-endpoints-review.png)

| 자료 | 참조 |
| --- | --- |
| 기준 구성도 | [TGW 직접 연결 방화벽 구성도](../v1/transit_gateway_attached_firewall/tgw-native-attach-full.png) |
| 검토 구성도 | [PNG](diagrams/0012-shared-ssm-endpoints-review.png) |
| 구성도 원본 | [Diagram-as-Code YAML](diagrams/0012-shared-ssm-endpoints-review.yaml) |
| 생성 도구 | AWS Diagram-as-Code MCP |

| 항목 | 검토 구성 |
| --- | --- |
| 공유 서비스 VPC | TGW 연결용 서브넷과 엔드포인트용 프라이빗 서브넷을 배치합니다. `ssm`, `ssmmessages`, `ec2messages` 인터페이스 엔드포인트를 하나씩 구성합니다. 신규 VPC에는 기존 VPC와 겹치지 않는 주소 범위를 지정합니다. |
| Route 53 Profile | 중앙 엔드포인트의 ARN과 Spoke A·B를 Profile에 연결합니다. 전환 후 두 Spoke는 기존 SSM 서비스 이름을 조회할 때 중앙 엔드포인트의 사설 IP를 받습니다. |
| TGW 경로 | 공유 서비스 VPC의 연결을 기존 Spoke 라우팅 테이블에 연결합니다. 신규 VPC의 주소 범위는 Inspection 라우팅 테이블에 전파합니다. 엔드포인트 서브넷의 라우팅 테이블에는 두 Spoke의 주소 범위를 목적지로 하는 TGW 복귀 경로를 추가합니다. |
| HTTPS 접근 | 중앙 엔드포인트 보안 그룹은 두 Spoke의 주소 범위에서 오는 TCP 443을 허용합니다. Network Firewall 규칙에서도 대상 SSM 통신을 허용하도록 확인합니다. |

| 통신 | 목표 경로 |
| --- | --- |
| SSM 요청 | Spoke → TGW Spoke 라우팅 테이블 → Network Firewall → TGW Inspection 라우팅 테이블 → 공유 서비스 VPC의 인터페이스 엔드포인트 → AWS PrivateLink → Systems Manager |
| SSM 응답 | 인터페이스 엔드포인트 → TGW Spoke 라우팅 테이블 → Network Firewall → TGW Inspection 라우팅 테이블 → 요청한 Spoke |
| 인터넷 송신 | Spoke → TGW → Network Firewall → TGW → Egress VPC → Zonal NAT Gateway → 인터넷 게이트웨이 |

같은 서비스 이름에 대한 로컬 프라이빗 DNS 설정은 Profile보다 우선합니다. 중앙 엔드포인트로 전환할 때 각 Spoke에서 SSM 서비스 이름의 DNS 응답과 HTTPS 왕복 통신을 확인합니다. 이 구성도는 배포 전 검토 설계입니다.

#### 6.1.1. 기업 사례

AWS와 FIS는 2026년 5월 11일, 7개 리전의 수백 개 VPC에 분산된 약 13,000개 엔드포인트를 리전별 공유 서비스 VPC로 통합한 사례를 공개했습니다. FIS는 TGW로 애플리케이션 VPC를 연결하고, 직접 관리하는 프라이빗 호스팅 영역을 Route 53 Profiles로 공유했습니다. [AWS와 FIS의 엔드포인트 중앙화 사례](https://aws.amazon.com/blogs/networking-and-content-delivery/how-fis-centralized-13000-vpc-endpoints-to-strengthen-security-and-simplify-operations/)
