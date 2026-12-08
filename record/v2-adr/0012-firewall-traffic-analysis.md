# ADR-0012: Network Firewall 트래픽 분석 모드 적용 여부

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 현재 방화벽에는 트래픽 분석 모드 설정이 없습니다. 일부 규칙은 HTTP Host·TLS SNI를 일치 조건으로 사용합니다. |
| 결정할 사항 | 분석 모드를 적용할지 결정합니다. 적용하는 경우 HTTP Host·TLS SNI 중 수집할 유형을 정합니다. |
| 기존 결정 | ADR-0005의 허용 목록과 서버 방향 기본 차단 결정은 유지합니다. 분석 보고서는 허용 목록을 자동으로 적용하지 않습니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 관측 대상 | HTTP Host와 TLS SNI 중 필요한 도메인 통계를 정합니다. |
| 관측 기간 | 활성화 이후 수집한 데이터와 최근 30일의 보고 범위가 분석 목적에 맞는지 확인합니다. |
| 활용 방식 | 도메인의 업무 필요성을 검토할 담당자와 보고서 생성 시점을 정합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 분석 모드 미적용 | 트래픽 분석 보고서용 관측 미적용 | **지원** · 방화벽에서 분석 유형을 생략하면 기본값인 빈 목록 적용 (`enabled_analysis_types`) |
| 2 | HTTP Host 분석 적용 | HTTP Host 분석 활성화 | **지원** · 방화벽에서 HTTP Host 분석 활성화 (`enabled_analysis_types`의 `HTTP_HOST`) |
| 3 | TLS SNI 분석 적용 | TLS SNI 분석 활성화 | **지원** · 방화벽에서 TLS SNI 분석 활성화 (`enabled_analysis_types`의 `TLS_SNI`) |
| 4 | 두 분석 유형 적용 | HTTP Host·TLS SNI 분석 동시 활성화 | **지원** · 방화벽에서 HTTP Host와 TLS SNI 분석 동시 활성화 (`enabled_analysis_types`의 `HTTP_HOST`, `TLS_SNI`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 4. 두 분석 유형 적용 |
| 결정 이유 | HTTP Host와 TLS SNI 분석을 함께 활성화하여 방화벽이 HTTP와 HTTPS 트래픽에서 관측한 도메인을 확인합니다. Network Firewall 보고서는 도메인별 접속 시도 횟수와 고유 출발지 IP 수를 제공합니다. 운영자는 이 통계를 도메인의 업무 필요성과 ADR-0005의 허용 목록 반영 여부를 검토하는 데 사용합니다. [AWS 트래픽 분석 보고서 문서](https://docs.aws.amazon.com/network-firewall/latest/developerguide/reporting.html) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 분석 모드 활성화 | AWS는 활성화 이후 데이터를 수집합니다. 활성화 이전 트래픽은 보고서에 포함하지 않습니다. |
| 보고서 생성 | 보고서는 생성 시점 기준 최근 30일을 대상으로 합니다. 운영자는 조회 시작일과 종료일을 지정할 수 없습니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 분석 유형 | 설정한 유형과 보고서의 HTTP Host·TLS SNI 통계가 일치하는지 확인합니다. |
| 관측 기간 | 활성화 시점과 보고서 생성 시점을 기준으로 데이터 포함 범위를 확인합니다. |
| 정책 반영 | 관측 도메인의 업무 필요성과 허용 목록 반영 여부를 별도로 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 분석 모드 미적용 | 분석 모드와 보고서 생성 요청을 추가하지 않습니다. | 이 기능의 도메인별 관측 통계를 제공하지 않습니다. | 기존 규칙과 로그 조회는 유지합니다. |
| 2. HTTP Host 분석 적용 | HTTP Host의 접속 관측 통계를 확인합니다. | TLS SNI 분석은 포함하지 않습니다. | 보고서 생성과 업무 필요성 판단은 운영자가 담당합니다. |
| 3. TLS SNI 분석 적용 | TLS SNI의 접속 관측 통계를 확인합니다. | HTTP Host 분석은 포함하지 않습니다. | TLS SNI 분석 설정만으로 TLS 복호화 검사를 적용하지 않습니다. |
| 4. 두 분석 유형 적용 | 두 유형의 관측 통계를 확인합니다. | 운영자가 두 유형의 보고서와 도메인 목록을 검토합니다. | 허용 목록과 분석 결과는 별도로 관리합니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 보고서 생성 | 운영자가 보고서 생성을 요청합니다. 트래픽 유형별 생성 한도는 30일당 한 개입니다. |
| 결과·유지 기간 | 보고서는 최대 1,000개 결과를 포함합니다. AWS는 30일 뒤 보고서를 삭제합니다. |
| 결과의 의미 | 관측 도메인은 접속 통계입니다. 관측했다는 사실만으로 안전성이나 업무 필요성을 판단할 수 없습니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 방화벽·규칙 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| 분석·보고 범위 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/reporting.html) |
| 생성 요청 인수 | [원문](https://docs.aws.amazon.com/boto3/latest/reference/services/network-firewall/client/start_analysis_report.html) |
| Provider 방화벽 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/networkfirewall_firewall) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0005 | [문서](0005-stateful-default-actions.md) |
| ADR-0010 | [문서](0010-firewall-log-retention-and-types.md) |

