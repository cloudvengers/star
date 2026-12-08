# ADR-0019: TGW Network Manager 등록 여부

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 코드에는 TGW Network Manager 등록 리소스가 없습니다. TGW 연결과 검사 경로는 Terraform에서 구성합니다. |
| 결정할 사항 | 현재 조회 구성을 유지할지, TGW를 글로벌 네트워크에 등록하여 연결 구조·이벤트·지표를 조회할지 결정합니다. |
| 기존 결정 | ADR-0003의 목적지 기반 라우팅과 ADR-0004의 TGW 중앙 검사 구성을 유지합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 조회 목적 | TGW 연결 구조와 네트워크 이벤트·지표를 함께 확인할 필요가 있는지 검토합니다. |
| 등록 대상 | 조회할 TGW와 사용할 글로벌 네트워크를 정합니다. |
| 관리 범위 | 등록과 조회 구성의 담당 범위를 정하고 기존 경로 관리와 구분합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 현재 조회 구성 유지 | TGW Network Manager 등록 추가 없음 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | 글로벌 네트워크에 TGW 등록 | 기존 또는 신규 글로벌 네트워크에 TGW 등록 | **지원** · TGW를 글로벌 네트워크에 등록하고 필요 시 글로벌 네트워크 생성 (`aws_networkmanager_transit_gateway_registration`, `aws_networkmanager_global_network`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 2. 글로벌 네트워크에 TGW 등록 |
| 결정 이유 | TGW를 글로벌 네트워크에 등록해 Network Manager의 토폴로지 화면에서 TGW와 연결 리소스의 관계를 시각화합니다. 운영자는 같은 콘솔에서 TGW별 송수신 트래픽과 경로 부재·Blackhole 경로로 인한 손실 지표를 조회할 수 있습니다. 이벤트 수집을 구성하면 VPC와 Network Firewall의 TGW 연결 생성·삭제 시점도 확인할 수 있어, 손실 지표와 연결 변경 이력을 대조해 조사할 구간을 좁힐 수 있습니다. [AWS Network Manager 대시보드](https://docs.aws.amazon.com/network-manager/latest/tgwnm/nm-monitoring-console.html) · [AWS 네트워크 변경 이벤트](https://docs.aws.amazon.com/network-manager/latest/tgwnm/monitoring-events.html) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| TGW 등록 | AWS는 등록한 TGW의 연결 구조와 네트워크 이벤트·지표를 제공합니다. 운영자는 글로벌 네트워크·등록·조회 구성을 관리합니다. |
| 경로 관리 | TGW 등록만으로 트래픽 경로를 변경하지 않습니다. 기존 라우팅 테이블과 검사·복귀 경로는 계속 관리합니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 등록 관계 | 등록한 TGW와 글로벌 네트워크가 의도한 대상인지 확인합니다. |
| 조회 결과 | 연결 구조가 실제 TGW 연결과 일치하는지 확인합니다. 필요한 이벤트·지표를 조회할 수 있는지 확인합니다. |
| 기존 경로 | 등록 전후의 라우팅 테이블·연결과 검사·복귀 경로가 같은지 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 현재 조회 구성 유지 | 글로벌 네트워크와 TGW 등록을 추가하지 않습니다. | 등록을 통해 제공하는 연결 구조·이벤트·지표 조회를 사용하지 않습니다. | 기존 TGW 구성과 경로 관리는 유지합니다. |
| 2. 글로벌 네트워크에 TGW 등록 | 등록한 TGW의 연결 구조와 네트워크 이벤트·지표를 조회합니다. | 운영자가 글로벌 네트워크, TGW 등록과 조회 구성을 관리합니다. | Cloud WAN Service Insertion을 적용하는 결정은 아닙니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 글로벌 네트워크 | 기존 글로벌 네트워크를 사용할 수 있습니다. 별도 글로벌 네트워크가 필요한 경우 새로 생성합니다. |
| 관측과 분석 | 연결 구조 조회와 정적 경로 분석은 별도 기능입니다. Reachability Analyzer 적용 여부는 ADR-0020에서 다룹니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 TGW | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/transit_gateway.tf) |
| 연결 구조·지표 | [원문](https://docs.aws.amazon.com/network-manager/latest/tgwnm/nm-visualize-tgw.html) |
| Provider 글로벌 네트워크 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkmanager_global_network) |
| Provider TGW 등록 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkmanager_transit_gateway_registration) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0003 | [문서](0003-transit-gateway-routing.md) |
| ADR-0004 | [문서](0004-cloud-wan-service-insertion.md) |
| ADR-0020 | [문서](0020-network-reachability-analysis.md) |

