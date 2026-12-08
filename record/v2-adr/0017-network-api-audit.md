# ADR-0017: Network Firewall API 감사 기록 방식 선택

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 현재 코드에는 CloudTrail Trail 리소스가 없습니다. AWS 계정의 별도 Trail 구성 여부는 이 코드만으로 확인할 수 없습니다. |
| 제공 기록 | CloudTrail의 이벤트 기록에서 각 리전의 최근 90일 관리 이벤트를 조회할 수 있습니다. |
| 결정할 사항 | 이벤트 기록으로 조회할지, Network Firewall API 이벤트를 S3에 계속 전달하는 Trail을 구성할지 결정합니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 감사 기간 | 최근 90일 관리 이벤트 외에 별도로 보관할 기록이 필요한지 확인합니다. |
| 기록 범위 | Network Firewall API 호출의 주체·시점·요청 중 감사에 필요한 항목과 수집 범위를 정합니다. |
| 저장·조회 | S3 목적지, 쓰기·조회 권한과 보관 조건을 정합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | CloudTrail 이벤트 기록 사용 | 별도 Trail 추가 없이 리전별 최근 90일 관리 이벤트 조회 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | CloudTrail Trail 구성 | API 이벤트를 S3에 계속 전달하는 Trail 구성 | **지원** · 관리 API 이벤트를 S3에 전달하는 Trail 생성 및 목적지 버킷 지정 (`aws_cloudtrail`, `s3_bucket_name`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 1. CloudTrail 이벤트 기록 사용 |
| 결정 이유 | CloudTrail은 각 리전의 최근 90일 관리 이벤트를 기본으로 제공합니다. 운영자는 이벤트 기록에서 방화벽 정책이나 로그 구성을 변경한 API 호출의 주체, 시점, 요청 내용을 확인할 수 있으므로, 이를 Network Firewall의 최근 변경 이력 감사에 사용합니다. [AWS CloudTrail 이벤트 기록](https://docs.aws.amazon.com/awscloudtrail/latest/userguide/view-cloudtrail-events.html) · [AWS Network Firewall API 감사](https://docs.aws.amazon.com/network-firewall/latest/developerguide/logging-using-cloudtrail.html) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| Trail 구성 | 운영자가 수집 범위, S3 목적지와 권한을 구성합니다. 로그 파일의 보관·조회 조건도 관리합니다. |
| 감사 범위 | CloudTrail은 API 호출을 기록합니다. 실제 패킷의 전달·차단 결과는 방화벽·흐름 로그에서 확인합니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 기존 Trail | 계정에 같은 수집 범위의 Trail이 이미 있는지 확인합니다. |
| API 기록 | 대상 API 호출의 주체·시점·요청을 이벤트에서 확인합니다. |
| S3 전달 | Trail을 구성한 경우 로그 파일의 목적지 전달과 조회 권한을 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. CloudTrail 이벤트 기록 사용 | 별도 Trail 없이 최근 90일 관리 이벤트를 조회합니다. | 이벤트 기록만으로 S3에 계속 전달하는 구성을 제공하지 않습니다. | 조회 범위는 리전별 관리 이벤트입니다. |
| 2. CloudTrail Trail 구성 | API 이벤트를 지정한 S3 목적지에 계속 기록합니다. | S3 목적지·권한과 보관·조회 조건을 관리해야 합니다. | 패킷 검사 결과와 API 변경 기록은 별도입니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 기록 대상 | Network Firewall API 호출의 주체·시점·요청을 감사에 사용합니다. |
| 설정 평가와의 구분 | API 호출 기록은 현재 설정의 준수 여부 평가와 다릅니다. 설정 평가의 적용 여부는 ADR-0018에서 다룹니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 코드 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/) |
| Network Firewall API 감사 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/logging-using-cloudtrail.html) |
| CloudTrail 이벤트 기록 | [원문](https://docs.aws.amazon.com/awscloudtrail/latest/userguide/view-cloudtrail-events.html) |
| Provider Trail | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/cloudtrail) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0010 | [문서](0010-firewall-log-retention-and-types.md) |
| ADR-0013 | [문서](0013-network-flow-logs.md) |
| ADR-0018 | [문서](0018-network-firewall-config-rules.md) |

