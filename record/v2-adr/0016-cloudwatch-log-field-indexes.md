# ADR-0016: CloudWatch Logs 필드 인덱스 적용 여부

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 코드에는 CloudWatch Logs의 사용자 지정 필드 인덱스 정책이 없습니다. |
| 결정할 사항 | 현재 조회 구성을 유지할지, 로그 그룹별 사용자 지정 필드 인덱스 정책을 추가할지 결정합니다. |
| 적용 범위 | 필드 인덱스 정책은 Standard 클래스의 JSON·구조화된 서비스 로그에 적용합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 조회 조건 | 조회에 자주 사용하는 필드와 =·IN 조건을 확인합니다. |
| 로그 형식 | 대상 그룹의 클래스와 로그 형식이 인덱스 조건을 충족하는지 확인합니다. |
| 시간 범위 | 정책 생성 이후 수집한 이벤트와 30일 인덱스 유지 기간이 조회 목적에 맞는지 확인합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 사용자 지정 정책 미구성 유지 | 현재 조회 방식과 기존 인덱스 구성 유지 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | 로그 그룹별 필드 인덱스 추가 | 대상 로그 그룹과 인덱싱할 필드 지정 | **지원** · 대상 로그 그룹과 인덱싱할 필드를 지정하는 정책 구성 (`aws_cloudwatch_log_index_policy`, `log_group_name`, `policy_document`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 1. 사용자 지정 정책 미구성 유지 |
| 결정 이유 | CloudWatch Logs는 Standard 로그 그룹에 기본 필드 인덱스를 제공합니다. 또한 Logs Insights에서 `=` 또는 `IN` 조건으로 자주 조회한 필드를 조회 이력에 따라 자동으로 인덱싱합니다. 반복 조회할 필드가 정해질 때까지 중앙 로그 그룹의 조회에는 기본 인덱스와 자동 인덱스를 활용합니다. [AWS 필드 인덱스 문서](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/CloudWatchLogs-Field-Indexing.html) · [AWS 자동 인덱싱 문서](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/CloudWatchLogs-Field-Indexing-Automatic.html) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 인덱스 정책 추가 | AWS는 정책 생성 이후 수집한 로그에 해당 정책의 인덱스를 적용합니다. 기존 수집 로그에 소급 적용하지 않습니다. |
| 조회 조건 선택 | 인덱스 필드의 =·IN 조건은 검색량을 줄일 수 있습니다. like 조건은 필드 인덱스를 사용하지 않습니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 그룹·필드 | Standard 클래스와 구조화된 로그 형식, 인덱스 필드 이름을 확인합니다. |
| 인덱스 사용 | 대상 중앙 로그 그룹에 사용자 지정 필드 인덱스 정책이 없는지 확인합니다. 기본·자동 인덱스가 적용된 필드를 `=` 또는 `IN` 조건으로 조회하여 결과와 검색량을 확인합니다. |
| 유지 기간 | 이벤트 수집 후 30일의 인덱스 유지 기간과 로그 그룹의 보관 기간을 구분하여 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 사용자 지정 정책 미구성 유지 | 인덱싱할 필드와 정책을 추가로 관리하지 않습니다. | 사용자 지정 필드 인덱스로 해당 필드 조회의 검색량을 줄이지 않습니다. | 사용자 지정 정책이 없다는 사실이 모든 인덱스의 부재를 뜻하지는 않습니다. |
| 2. 로그 그룹별 필드 인덱스 추가 | 조건에 맞는 동등 비교 조회에서 검색량을 줄일 수 있습니다. | 운영자가 대상 그룹·필드와 조회 조건을 관리합니다. | 과거 로그 소급 적용과 like 조건의 인덱스 사용은 지원하지 않습니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 인덱스 유지 | AWS는 각 이벤트의 인덱스를 이벤트 수집 시점부터 30일간 유지합니다. |
| 보관 기간 | 인덱스 유지 기간은 로그 그룹의 보관 기간을 변경하지 않습니다. |
| 중앙화와의 관계 | 중앙화 적용 여부와 별도로 인덱스를 사용할 로그 그룹을 지정합니다. |
| 향후 고려 사항 | 반복 조회할 필드가 정해지고 조회 빈도와 관계없이 해당 필드의 인덱싱을 유지할 필요가 생기면 2. 로그 그룹별 필드 인덱스 추가를 검토합니다. 중앙 목적지의 대상 Standard 로그 그룹과 필드 이름을 지정합니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 로그 그룹 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| 필드 인덱스 동작 | [원문](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/CloudWatchLogs-Field-Indexing.html) |
| 로그 클래스 조건 | [원문](https://docs.aws.amazon.com/AmazonCloudWatchLogs/latest/APIReference/API_PutIndexPolicy.html) |
| 조회 조건 | [원문](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/CWL_QuerySyntax-Filter.html) |
| Provider 인덱스 정책 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/cloudwatch_log_index_policy) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0010 | [문서](0010-firewall-log-retention-and-types.md) |
| ADR-0015 | [문서](0015-cloudwatch-logs-centralization.md) |

