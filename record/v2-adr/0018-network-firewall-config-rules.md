# ADR-0018: Network Firewall의 AWS Config 규칙 적용 여부

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 코드에는 AWS Config 규칙과 Configuration Recorder 리소스가 없습니다. 코드는 방화벽의 FLOW·ALERT 로그 목적지를 지정합니다. |
| 결정할 사항 | AWS Config 평가를 추가할지, 로그 설정과 삭제 보호 중 어떤 항목을 평가할지 결정합니다. |
| 선택 관계 | 로그 설정 규칙과 삭제 보호 규칙은 함께 적용할 수 있습니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 평가 대상 | 로그 유형의 설정 여부와 삭제 보호 설정 중 필요한 평가 범위를 정합니다. |
| 기록 구성 | 해당 리전의 Recorder, 기록 범위와 전달 채널을 확인합니다. |
| 평가 이후 | 준수하지 않은 설정을 확인할 담당자와 필요한 변경·교정 작업을 정합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 관리형 규칙 미구성 유지 | AWS Config 규칙 추가 없음 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | 로그 설정 규칙 적용 | `NETFW_LOGGING_ENABLED`로 지정한 로그 유형의 설정 여부 평가 | **지원** · 평가할 로그 유형을 지정해 관리형 로그 설정 규칙 구성 (`aws_config_config_rule`, `NETFW_LOGGING_ENABLED`, `input_parameters`의 JSON 키 `logType`)<br>**지원** · 새 Recorder가 필요한 경우 Recorder와 전달 채널 생성 및 기록 시작 설정 (`aws_config_configuration_recorder`, `aws_config_delivery_channel`, `aws_config_configuration_recorder_status`) |
| 3 | 삭제 보호 규칙 적용 | `NETFW_DELETION_PROTECTION_ENABLED`로 방화벽의 삭제 보호 설정 평가 | **지원** · 방화벽의 삭제 보호 설정을 평가하는 관리형 규칙 구성 (`aws_config_config_rule`, `NETFW_DELETION_PROTECTION_ENABLED`)<br>**지원** · 새 Recorder가 필요한 경우 Recorder와 전달 채널 생성 및 기록 시작 설정 (`aws_config_configuration_recorder`, `aws_config_delivery_channel`, `aws_config_configuration_recorder_status`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 2. 로그 설정 규칙 적용 + 3. 삭제 보호 규칙 적용 |
| 결정 이유 | AWS Config 관리형 규칙으로 방화벽의 로그 설정과 삭제 보호를 자동 평가합니다. `NETFW_LOGGING_ENABLED`는 `logType = both`로 설정하여 FLOW와 ALERT의 구성 여부를 주기적으로 확인합니다. `NETFW_DELETION_PROTECTION_ENABLED`는 방화벽 구성이 변경될 때 삭제 보호가 활성화되어 있는지 확인합니다. AWS Config가 두 설정의 준수 여부를 판정하므로, 운영자는 설정을 반복해서 직접 점검하는 작업을 줄이고 기준을 충족하지 못한 항목을 확인할 수 있습니다. [AWS 로그 설정 규칙](https://docs.aws.amazon.com/config/latest/developerguide/netfw-logging-enabled.html) · [AWS 삭제 보호 규칙](https://docs.aws.amazon.com/config/latest/developerguide/netfw-deletion-protection-enabled.html) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 관리형 규칙 적용 | 해당 리전의 Configuration Recorder가 필요합니다. 기존에 운영하는 Recorder와 전달 채널은 재사용할 수 있습니다. |
| 평가 결과 활용 | 설정 준수 판정만으로 실제 로그 도착을 입증할 수는 없습니다. 삭제 보호 규칙도 보호를 자동으로 활성화하지 않습니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| Recorder | 기록 상태와 범위를 확인합니다. 삭제 보호 변경 평가에는 방화벽을 기록 범위에 포함합니다. |
| 규칙 조건 | 로그 규칙의 logType과 평가 대상, 두 규칙의 지원 리전을 각각 확인합니다. |
| 평가 동작 | 로그 설정은 주기적 평가에서, 삭제 보호는 구성 변경 평가에서 의도한 결과를 내는지 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 관리형 규칙 미구성 유지 | Recorder와 관리형 규칙을 이 결정으로 추가하지 않습니다. | 해당 규칙의 자동 설정 평가를 사용하지 않습니다. | API 변경 기록과 실제 로그 조회는 별도입니다. |
| 2. 로그 설정 규칙 적용 | 지정한 FLOW·ALERT 로그 유형의 설정 여부를 주기적으로 확인합니다. | 평가할 로그 유형과 Recorder 구성을 관리해야 합니다. | 목적지의 실제 로그 수신 여부는 별도로 확인합니다. |
| 3. 삭제 보호 규칙 적용 | 구성 변경 시 방화벽의 삭제 보호 설정을 평가합니다. | 방화벽 기록 범위와 평가 후 조치를 관리해야 합니다. | AWS Config 규칙은 삭제 보호를 자동으로 활성화하지 않습니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 로그 유형 | NETFW_LOGGING_ENABLED의 logType은 alert·flow·both를 사용합니다. FLOW·ALERT 모두를 요구하면 both를 명시합니다. |
| 평가 시점 | NETFW_LOGGING_ENABLED는 주기적으로 평가합니다. NETFW_DELETION_PROTECTION_ENABLED는 구성 변경 시 평가합니다. |
| Recorder 시작 | 고객 관리 Recorder를 새로 구성하면 IAM 역할·기록 범위·S3 전달 채널을 지정하고 기록을 시작합니다. |
| 리전 조건 | 두 관리형 규칙의 지원 리전은 서로 다릅니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 코드 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/) |
| 현재 로그 구성 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/firewall.tf) |
| 로그 설정 규칙 | [원문](https://docs.aws.amazon.com/config/latest/developerguide/netfw-logging-enabled.html) |
| 삭제 보호 규칙 | [원문](https://docs.aws.amazon.com/config/latest/developerguide/netfw-deletion-protection-enabled.html) |
| Provider Config 규칙 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/config_config_rule) |
| Provider Recorder | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/config_configuration_recorder) |
| Provider 전달 채널 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/config_delivery_channel) |
| Provider Recorder 상태 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/config_configuration_recorder_status) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0010 | [문서](0010-firewall-log-retention-and-types.md) |
| ADR-0017 | [문서](0017-network-api-audit.md) |

