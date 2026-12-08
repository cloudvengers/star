# ADR-0014: 중앙 네트워크 지표와 경보 방식 선택

## 1. Context and Problem Statement(배경 및 문제 정의)

| 항목 | 내용 |
| --- | --- |
| 현재 구성 | 현재 코드에는 CloudWatch 경보 리소스가 없습니다. Network Firewall의 ALERT 로그는 CloudWatch 경보와 별도입니다. |
| 결정할 사항 | 경보를 추가할지, 개별 지표·Metric Math·이상 탐지 중 어떤 방식을 사용할지 결정합니다. |
| 선택 관계 | 대상 지표와 목적에 따라 경보 방식을 함께 사용할 수 있습니다. |
| 기존 결정 | ADR-0003의 목적지 기반 라우팅을 유지합니다. PBR 적용 여부를 이 ADR에서 다시 결정하지 않습니다. |

## 2. Decision Drivers(결정 기준)

| 판단 항목 | 확인할 내용 |
| --- | --- |
| 감시 대상 | 규칙 차단, TGW 경로 손실, NAT 포트 할당 실패와 연결·처리량 중 감시할 대상을 정합니다. |
| 평가 방식 | 고정 임계값, 여러 지표의 수식, 학습한 예상 범위 중 비교 기준을 정합니다. |
| 통보 조건 | 통계·차원·평가 기간, 누락 데이터 처리와 통보 작업을 정합니다. |

## 3. Considered Options(검토한 선택안)

| 번호 | 선택안 | 변경 내용 | AWS Provider 6.73.0 지원 여부 |
| --- | --- | --- | --- |
| 1 | 경보 미구성 유지 | CloudWatch 경보 추가 없음 | **해당 없음** · 추가 Provider 설정 없음 |
| 2 | 개별 지표 경보 구성 | 지표를 고정 임계값과 비교 | **지원** · 단일 지표를 고정 임계값과 비교하는 CloudWatch 경보 구성 (`aws_cloudwatch_metric_alarm`의 `metric_name`, `threshold`) |
| 3 | Metric Math 경보 구성 | 여러 지표의 수식 결과 평가 | **지원** · 여러 지표의 수식 결과를 기준으로 CloudWatch 경보 구성 (`aws_cloudwatch_metric_alarm`의 `metric_query`) |
| 4 | 이상 탐지 경보 구성 | 지표를 학습한 예상 범위의 상한·하한과 비교 | **지원** · 예상 범위를 나타내는 수식 결과를 임계값으로 사용하는 CloudWatch 경보 구성 (`aws_cloudwatch_metric_alarm`의 `ANOMALY_DETECTION_BAND`, `threshold_metric_id`) |

## 4. Decision Outcome(결정 결과)

| 항목 | 내용 |
| --- | --- |
| 선택 결과 | 2. 개별 지표 경보 구성 + 3. Metric Math 경보 구성 |
| 결정 이유 | TGW의 경로 부재·Blackhole 경로로 인한 패킷 손실과 NAT Gateway의 포트 할당 실패는 개별 지표를 고정 임계값과 비교하여 감시합니다. NAT Gateway의 패킷 드롭 비율은 Metric Math로 계산합니다. 드롭한 패킷 수를 양방향에서 수신한 전체 패킷 수로 나누어, 트래픽 양이 달라져도 전체 수신량 대비 손실 비율을 비교할 수 있습니다. [AWS TGW 지표](https://docs.aws.amazon.com/vpc/latest/tgw/transit-gateway-cloudwatch-metrics.html) · [AWS 권장 경보](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/Best_Practice_Recommended_Alarms_AWS_Services.html) · [AWS NAT 지표 및 드롭 비율 계산식](https://docs.aws.amazon.com/vpc/latest/userguide/metrics-dimensions-nat-gateway.html) |

### 4.1. Consequences(영향)

| 적용 조건 | 영향 |
| --- | --- |
| 경보 추가 | AWS는 구성한 조건으로 경보를 평가합니다. 운영자는 의도한 정책 차단과 장애 징후를 구분하고 통보 조건을 관리합니다. |
| 누락 데이터 처리 | AWS는 일부 Classic 방화벽 지표를 값이 0이 아닐 때 발행합니다. 지표 부재만으로 장애나 정상 상태를 확정할 수는 없습니다. |

### 4.2. Confirmation(검증)

| 검증 대상 | 검증 기준 |
| --- | --- |
| 차원·통계 | NAT 유형별 차원과 지표별 Sum·Maximum 통계를 확인합니다. |
| 수식·누락 | 분모가 0인 구간과 누락 데이터의 처리 결과가 의도한 경보 상태와 일치하는지 확인합니다. |
| 평가·통보 | 평가 조건을 충족한 사례와 충족하지 않은 사례에서 경보 상태와 통보 동작을 확인합니다. |

## 5. Pros and Cons of the Options(선택안별 장단점)

| 선택안 | 장점과 근거 | 단점과 근거 | 중립적 영향·조건 |
| --- | --- | --- | --- |
| 1. 경보 미구성 유지 | 임계값과 경보 통보 설정을 추가하지 않습니다. | CloudWatch 경보의 자동 평가·통보를 사용하지 않습니다. | 기존 로그와 서비스 지표의 조회는 별도입니다. |
| 2. 개별 지표 경보 구성 | 특정 지표의 수치를 명시한 임계값과 비교합니다. | 운영자가 지표별 임계값을 정하고 관리합니다. | 정상적인 정책 차단도 드롭·거부 지표에 포함할 수 있습니다. |
| 3. Metric Math 경보 구성 | 드롭 비율 등 여러 지표의 관계를 평가합니다. | 차원·기간·통계와 분모가 0인 구간의 처리 방식을 정해야 합니다. | 기본 산술식에서 0으로 나누면 AWS가 해당 데이터점을 제외합니다. |
| 4. 이상 탐지 경보 구성 | CloudWatch가 학습한 예상 범위와 지표를 비교합니다. | 운영자가 범위의 폭과 비교 방향, 평가·통보 조건을 정해야 합니다. | 예상 범위 이탈만으로 장애 원인을 판정할 수는 없습니다. |

## 6. More Information(추가 정보)

| 항목 | 내용 |
| --- | --- |
| 대상 버전 | Terraform 1.17.2 · AWS Provider 6.73.0 |
| 지표 기준 | 통합 문서 7절의 Classic 방화벽·TGW·NAT 지표 정의를 기준으로 합니다. DroppedPackets는 규칙 동작으로 드롭한 패킷 수입니다. |
| NAT 차원 | Regional NAT는 NatGatewayId와 AvailabilityZone을 함께 사용합니다. Zonal NAT는 NatGatewayId를 사용합니다. |
| NAT 통계 | ErrorPortAllocation·PacketsDropCount는 Sum, ActiveConnectionCount·PeakBytesPerSecond는 Maximum을 사용합니다. |
| DNS 검증 지표 | DNS 검증 지표는 xadr-01의 기능을 적용한 경우에 사용합니다. 해당 기능의 적용 여부는 아직 미결정입니다. |
| PBR 지표 | PacketDropCountNoPolicy는 PBR을 적용한 경우의 지표입니다. ADR-0003은 PBR을 적용하지 않고 목적지 기반 라우팅을 유지하기로 결정했습니다. |
| 학습 조건 | CloudWatch는 최대 2주의 데이터로 학습하고 다시 학습합니다. |
| 향후 고려 사항 | 4. 이상 탐지 경보 구성은 NAT Gateway의 활성 연결 수 또는 처리량에서 시간대·요일별 패턴을 확인한 뒤 검토합니다. CloudWatch가 학습한 예상 범위를 벗어나는 변화를 통보할 필요가 있는 지표를 대상으로 합니다. |

| 근거 자료 | 참조 |
| --- | --- |
| 통합 검토 문서 | [원문](../centralized-network-architecture-update-research.md) |
| 현재 코드 | [원문](../v1/transit_gateway_attached_firewall/pre_deployed/) |
| Provider 경보 | [원문](https://registry.terraform.io/providers/hashicorp/aws/6.73.0/docs/resources/cloudwatch_metric_alarm) |
| 방화벽 지표 | [원문](https://docs.aws.amazon.com/network-firewall/latest/developerguide/monitoring-cloudwatch.html) |
| TGW 지표 | [원문](https://docs.aws.amazon.com/vpc/latest/tgw/transit-gateway-cloudwatch-metrics.html) |
| NAT 지표·통계 | [원문](https://docs.aws.amazon.com/vpc/latest/userguide/metrics-dimensions-nat-gateway.html) |
| 수식 처리 | [원문](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/using-metric-math.html) |
| 이상 탐지 학습 | [원문](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch_Anomaly_Detection.html) |

| 관련 문서 | 참조 |
| --- | --- |
| ADR-0001 | [문서](0001-nat-gateway.md) |
| ADR-0003 | [문서](0003-transit-gateway-routing.md) |
| xadr-01 | [문서](xadr-01-route53-resolved-ip-validation.md) |
| ADR-0013 | [문서](0013-network-flow-logs.md) |

