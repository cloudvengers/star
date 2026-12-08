# v1 → v2 네트워크 아키텍처 변경

**도면 범례**　파란 양방향 실선은 요청과 응답이 오가는 경로입니다. 회색 점선은 VPC 연결이나 리소스 설정을 나타냅니다. 흰색 박스에 빨간 테두리와 ◆가 있으면 해당 버전의 비교 대상입니다.

## 1. NAT Gateway 전환

| 비교 대상 | v1 | v2 |
| --- | --- | --- |
| 배포 방식 | Egress VPC의 퍼블릭 서브넷에 Zonal NAT Gateway를 배치합니다. | Egress VPC에 Regional NAT Gateway를 자동 모드로 구성합니다. |
| 공인 IP 주소 | Elastic IP를 별도로 생성하여 NAT Gateway에 연결합니다. | NAT Gateway의 공인 IP 자동 할당을 사용합니다. |
| NAT 전용 서브넷 | NAT Gateway용 퍼블릭 서브넷을 구성합니다. | NAT Gateway용 퍼블릭 서브넷을 별도로 구성하지 않습니다. |
| NAT 측 라우팅 테이블 | 퍼블릭 서브넷의 라우팅 테이블을 생성하여 연결합니다. | Regional NAT Gateway가 제공하는 라우팅 테이블을 사용합니다. |
| Spoke 복귀 경로 | 퍼블릭 서브넷 라우팅 테이블에 두 Spoke CIDR의 TGW 복귀 경로를 설정합니다. | Regional NAT Gateway 라우팅 테이블에 두 Spoke CIDR의 TGW 복귀 경로를 설정합니다. |

코드 근거: [v1 NAT 구성](../v1/pre_deployed/egress_vpc.tf), [v2 NAT 구성](../v2/pre_deployed/modules/egress_vpc/main.tf), [v2 NAT 라우팅 테이블 참조](../v2/pre_deployed/modules/egress_vpc/outputs.tf#L11), [v2 복귀 경로](../v2/pre_deployed/modules/routing/main.tf#L4).

### v1 · 퍼블릭 서브넷의 Zonal NAT Gateway

![별도로 생성한 Elastic IP를 Zonal NAT Gateway에 연결하고, 퍼블릭 서브넷 경로표에서 두 Spoke로 복귀하는 구성](./nat-v1.png)

이미지 위치 · [record/nat-v1.png](./nat-v1.png)

### v2 · Egress VPC의 Regional NAT Gateway

![Regional NAT Gateway가 공인 IPv4를 자동 할당하고, 게이트웨이가 제공하는 경로표에서 두 Spoke로 복귀하는 구성](./nat-v2.png)

이미지 위치 · [record/nat-v2.png](./nat-v2.png)

## 2. SSM 엔드포인트 중앙화

| 비교 대상 | v1 | v2 |
| --- | --- | --- |
| VPC 구성 | Spoke A·B와 Egress VPC를 사용합니다. | Shared Services VPC를 추가하여 사용자 VPC가 3개에서 4개로 늘어납니다. |
| 엔드포인트 배치 | 각 Spoke의 워크로드 서브넷에 엔드포인트를 배치합니다. | Shared Services VPC의 엔드포인트 전용 서브넷에 배치합니다. |
| 서비스 구성 | 각 Spoke에 `ssm`·`ssmmessages` 엔드포인트를 생성하여 총 4개를 사용합니다. | 기존 두 서비스를 중앙화하고 `ec2messages`를 추가하여 총 3개를 공유합니다. |
| TGW 연결 | Spoke A·B와 Egress VPC를 TGW에 연결합니다. | Shared Services VPC의 연결용 서브넷과 TGW 연결을 추가하여 TGW VPC 연결이 3개에서 4개로 늘어납니다. |
| 프라이빗 DNS | 각 Spoke의 로컬 엔드포인트가 프라이빗 DNS를 제공합니다. | Route 53 Profile 하나에 중앙 엔드포인트 3개와 Spoke VPC 2개를 연결하여 프라이빗 DNS를 공유합니다. |
| SSM 통신 경로 | 각 Spoke가 같은 VPC의 엔드포인트에 접근하며, 응답도 VPC 내부에서 전달합니다. | 두 Spoke의 요청과 응답이 TGW와 기존 Network Firewall을 거쳐 중앙 엔드포인트와 오가도록 구성합니다. |
| 엔드포인트 보안 그룹 | 각 Spoke의 엔드포인트 보안 그룹이 같은 Spoke의 HTTPS 접근을 허용합니다. | 공유 엔드포인트 보안 그룹 하나가 두 Spoke의 HTTPS 접근을 허용합니다. |

코드 근거: [v1 엔드포인트 구성](../v1/pre_deployed/vpc_endpoints.tf), [v2 공유 VPC·엔드포인트·DNS 구성](../v2/pre_deployed/modules/shared_services/main.tf), [v2 TGW 연결 대상](../v2/pre_deployed/main.tf#L101), [v2 왕복 경로](../v2/pre_deployed/modules/routing/main.tf).

### v1 · 각 Spoke의 로컬 엔드포인트

![각 Spoke의 EC2는 같은 VPC 안의 SSM 엔드포인트에 접속합니다. Spoke는 TGW에 연결되어 있지만 SSM 요청과 응답은 TGW와 방화벽을 거치지 않습니다.](./ssm-v1.png)

이미지 위치 · [record/ssm-v1.png](./ssm-v1.png)

### v2 · Shared Services VPC의 공유 엔드포인트

![Spoke의 SSM 요청은 TGW에서 방화벽 검사를 거친 뒤 같은 TGW를 통해 Shared Services VPC의 엔드포인트에 도달합니다. 응답도 역순으로 방화벽을 거칩니다.](./ssm-v2.png)

이미지 위치 · [record/ssm-v2.png](./ssm-v2.png)
