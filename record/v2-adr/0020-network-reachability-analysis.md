# ADR-0020: Reachability Analyzer 적용 여부

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 코드에는 Network Insights Path와 분석 실행 리소스가 없습니다. 현재 방화벽 정책은 Suricata 형식의 log_only 규칙 그룹을 참조합니다. |
| 결정할 사항 | 현재 확인 방식을 유지할지, Reachability Analyzer로 지원 범위의 정적 경로 분석을 추가할지 결정합니다. |
| 분석 범위 | AWS는 설정 모델을 분석하며 실제 패킷을 보내지 않습니다. TGW 직접 연결 방화벽 내부까지 전체 경로를 분석하는지 여부는 통합 문서에서 미확인 사항으로 남아 있습니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 분석 목적 | 출발지·목적지·프로토콜별 설정 경로를 확인할 필요가 있는지 검토합니다. |
| 지원 범위 | Reachability Analyzer가 현재 연결 유형과 방화벽 규칙을 분석할 수 있는지 확인합니다. |
| 검증 한계 | 정적 분석 결과와 실제 규칙 동작·응답 경로의 확인을 구분합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 정적 경로 분석 미구성 유지 | Network Insights Path와 분석 실행 리소스 추가 없음 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | 지원 범위의 정적 경로 분석 추가 | 분석 경로 정의, 별도 분석 실행, 결과와 지원 제한 확인 | **지원** · 정적 분석에 사용할 경로 정의 및 별도 분석 실행 (`aws_ec2_network_insights_path`, `aws_ec2_network_insights_analysis`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 2. 지원 범위의 정적 경로 분석 추가 |
| 결정 이유 | Reachability Analyzer에 출발지·목적지·프로토콜을 지정해 지원 범위의 네트워크 설정을 분석합니다. 분석 결과는 도달 가능한 경로의 구성 요소를 순서대로 보여주며, 도달할 수 없으면 라우팅 테이블의 경로 누락이나 보안 그룹·네트워크 ACL의 차단 등 원인이 되는 구성 요소를 표시합니다. 운영자는 분석 결과를 흐름 로그와 실제 통신 시험 결과에 대조하여 설정 문제의 조사 범위를 좁힙니다. [AWS Reachability Analyzer 동작과 지원 범위](https://docs.aws.amazon.com/vpc/latest/reachability/how-reachability-analyzer-works.html) · [AWS 라우팅 문제 해결 문서](https://docs.aws.amazon.com/vpc/latest/userguide/route-table-routes-troubleshoot.html) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 분석 적용 | 운영자는 출발지·목적지·프로토콜과 분석 실행을 관리합니다. 경로 정의만으로 분석을 실행하지는 않습니다. |
| 분석 제한 | Suricata 규칙과 도메인 목록은 지원하지 않습니다. TCP 경로가 TGW 라우팅 테이블을 통과하면 정방향만 분석합니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 경로·실행 | Network Insights Path의 대상과 분석 실행이 일치하는지 확인합니다. |
| 지원 제한 | 현재 TGW 직접 연결 경로의 분석 결과와 지원 제한 안내를 확인합니다. 분석하지 못한 구성 요소를 구분합니다. |
| 통신 대조 | 정적 결과와 실제 허용·차단·응답 통신을 별도로 확인합니다. 분석 결과만으로 방화벽 규칙의 동작을 판정하지 않습니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 정적 경로 분석 미구성 유지 | 분석 경로와 실행 리소스를 추가하지 않습니다. | Reachability Analyzer의 설정 모델 분석을 사용하지 않습니다. | 기존 경로·로그·실제 통신 확인은 별도입니다. |
| 2. 지원 범위의 정적 경로 분석 추가 | 패킷을 보내지 않고 지원 구성 요소의 설정 경로를 분석합니다. | Suricata 규칙과 도메인 목록, TGW TCP 응답 경로를 분석 결과로 검증할 수 없습니다. | 현재 TGW 직접 연결 방화벽의 전체 내부 경로 지원은 확인이 필요합니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 미확인 사항 | 확인한 공식 문서는 현재 TGW 직접 연결 방화벽의 내부 구간까지 전체 경로를 분석하는지 명시하지 않습니다. |
| 기존 결정 | ADR-0003·0004의 경로와 검사 구성을 유지합니다. 이 ADR은 경로 변경이나 규칙 교체를 결정하지 않습니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 방화벽 정책 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| 현재 TGW 경로 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/transit_gateway.tf) |
| 분석 방식·지원 제약 | [원문](https://docs.aws.amazon.com/vpc/latest/reachability/how-reachability-analyzer-works.html) |
| TGW 직접 연결 조건 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/tgw-firewall-considerations.html) |
| Provider 경로 정의 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/ec2_network_insights_path) |
| Provider 분석 실행 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/ec2_network_insights_analysis) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0003 | [문서](0003-transit-gateway-routing.md) |
| ADR-0004 | [문서](0004-cloud-wan-service-insertion.md) |
| ADR-0013 | [문서](0013-network-flow-logs.md) |
| ADR-0019 | [문서](0019-transit-gateway-network-manager.md) |

