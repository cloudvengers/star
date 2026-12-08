# ADR-0015: CloudWatch Logs 조직 중앙화 적용 여부

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | Network Firewall은 같은 계정·리전의 CloudWatch Logs 로그 그룹에 로그를 전달합니다. 조직 중앙화 규칙은 없습니다. |
| 결정할 사항 | 현재 저장 위치에서 조회할지, 조직 중앙화 규칙으로 새 로그를 목적지 계정·리전에 복제할지 결정합니다. |
| 관리 범위 | AWS는 규칙에 일치하는 로그를 복제합니다. 운영자는 원본 범위·필터, 목적지, 보관·조회·암호화 조건을 관리합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 조회 범위 | 여러 계정·리전의 네트워크 로그를 목적지에 모을 필요가 있는지 확인합니다. |
| 조직 조건 | 원본과 목적지의 조직 관계, 조직의 모든 기능, CloudWatch 신뢰 액세스를 확인합니다. |
| 복제 조건 | 대상 로그 그룹, 목적지 계정·리전, 복제본의 보관·조회·암호화 조건을 정합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 현재 로그 그룹에서 조회 | 조직 중앙화 규칙 추가 없이 원본 계정·리전에서 조회 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | CloudWatch Logs 조직 중앙화 적용 | 선택한 원본의 새 로그를 지정한 목적지로 복제 | **지원** · 조직 내 로그 복제 규칙 생성 및 복제할 로그 그룹 선택 (`aws_observabilityadmin_centralization_rule_for_organization`, `log_group_selection_criteria`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 2. CloudWatch Logs 조직 중앙화 적용 |
| 결정 이유 | 조직 중앙화 규칙에서 원본 계정·리전과 복제할 CloudWatch 로그 그룹을 지정합니다. AWS는 조건에 일치하는 새 로그를 같은 조직의 지정한 목적지 계정·리전으로 자동 복제합니다. 운영자는 방화벽 로그와 CloudWatch Logs로 전달한 네트워크 흐름 로그를 목적지에서 함께 조회하고, 원본 계정과 리전 정보로 출처를 확인할 수 있습니다. 중앙 로그 그룹의 보관 기간과 조회 권한도 목적지에서 관리합니다. [AWS 로그 중앙화 문서](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/CloudWatchLogs_Centralization.html) · [AWS 중앙화 운영 가이드](https://aws.amazon.com/blogs/mt/simplifying-log-management-using-amazon-cloudwatch-logs-centralization/) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 중앙화 적용 | 규칙 생성 후 원본에 수집한 로그를 복제합니다. 규칙 생성 전에 수집한 로그는 자동으로 복제하지 않습니다. |
| 관리 권한 | 관리 계정 또는 등록한 위임 관리자 계정이 규칙을 관리합니다. 관리 계정이 직접 관리하면 위임 관리자 등록은 선택 사항입니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 원본 선택 | 계정·리전·로그 그룹 필터가 수집할 중앙 네트워크 로그를 선택하는지 확인합니다. |
| 목적지 전달 | 규칙 생성 후의 로그가 목적지에 도착하고 필요한 주체가 조회할 수 있는지 확인합니다. |
| 암호화·보관 | 목적지의 보관 기간과 KMS 권한을 확인합니다. 고객 관리 키를 사용하면 LogsManaged=true 태그도 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 현재 로그 그룹에서 조회 | 복제 목적지와 조직 중앙화 규칙을 추가하지 않습니다. | 여러 계정·리전의 로그를 이 기능으로 한 목적지에 모으지 않습니다. | 각 로그 그룹의 보관 기간과 조회 권한을 관리합니다. |
| 2. CloudWatch Logs 조직 중앙화 적용 | AWS가 규칙에 일치하는 여러 계정·리전의 새 로그를 복제합니다. | 조직 전제 조건, 목적지와 암호화 권한을 구성해야 합니다. | 과거 로그는 원본에 남아 있고 조회 권한이 있을 때 원본에서 조회합니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 조직 범위 | 원본 계정과 목적지 계정은 같은 AWS Organizations 조직에 있어야 합니다. |
| 저장 암호화 | CloudWatch Logs는 저장 데이터를 기본 암호화합니다. 고객 관리 키의 권한은 운영자가 관리합니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 로그 그룹 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| 현재 Provider | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/provider.tf) |
| 중앙화 동작·암호화 | [원문](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/CloudWatchLogs_Centralization.html) |
| 조직 전제 조건 | [원문](https://aws.amazon.com/blogs/mt/simplifying-log-management-using-amazon-cloudwatch-logs-centralization/) |
| Provider 중앙화 규칙 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/observabilityadmin_centralization_rule_for_organization) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0010 | [문서](0010-firewall-log-retention-and-types.md) |
| ADR-0013 | [문서](0013-network-flow-logs.md) |
| ADR-0016 | [문서](0016-cloudwatch-log-field-indexes.md) |

