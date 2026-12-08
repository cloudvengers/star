# 방화벽 TLS 검사 CA

| 파일 | 역할 |
|---|---|
| [private_key.tf](private_key.tf) | RSA 개인 키 생성 및 Secrets Manager 보관 |
| [certificate.tf](certificate.tf) | 자체 서명 CA 인증서 발급 및 ACM 등록 |

| 출력 | 사용처 |
|---|---|
| `certificate_arn` | Network Firewall의 아웃바운드 TLS 검사 |
| `certificate_pem` | Spoke EC2 최초 부팅 시 신뢰할 CA 인증서 설치 |
