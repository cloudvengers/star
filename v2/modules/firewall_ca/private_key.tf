# -----------------------------------------------------------------------------
# CA 개인 키 생성 및 보관
# -----------------------------------------------------------------------------

# 검사 CA용 RSA 개인 키 임시 생성
ephemeral "tls_private_key" "main" {
  algorithm = "RSA"
  rsa_bits  = 2048
}

# 검사 CA 개인 키 보관용 Secrets Manager 시크릿
resource "aws_secretsmanager_secret" "main" {
  name        = "${var.project_name}/network-firewall/ca-private-key"
  description = "Private key for the Network Firewall inspection CA."
}

# 생성한 개인 키를 기록하는 시크릿 버전
resource "aws_secretsmanager_secret_version" "main" {
  secret_id                = aws_secretsmanager_secret.main.id
  secret_string_wo         = ephemeral.tls_private_key.main.private_key_pem
  secret_string_wo_version = 1
}

# 인증서 발급·등록에 사용할 개인 키 임시 조회
ephemeral "aws_secretsmanager_secret_version" "main" {
  secret_id  = aws_secretsmanager_secret.main.id
  version_id = aws_secretsmanager_secret_version.main.version_id
}
