# -----------------------------------------------------------------------------
# CA 인증서 발급 및 등록
# -----------------------------------------------------------------------------

# 방화벽 TLS 검사용 자체 서명 CA 인증서
resource "tls_self_signed_cert" "main" {
  private_key_pem_wo         = ephemeral.aws_secretsmanager_secret_version.main.secret_string
  private_key_pem_wo_version = 1
  is_ca_certificate          = true
  set_authority_key_id       = true
  set_subject_key_id         = true
  validity_period_hours      = 8760
  early_renewal_hours        = 720
  allowed_uses               = ["digital_signature", "cert_signing", "crl_signing"]

  subject {
    common_name = "${var.project_name} Inspection CA"
  }
}

# Network Firewall에서 사용할 CA 인증서의 ACM 등록
resource "aws_acm_certificate" "main" {
  certificate_body       = tls_self_signed_cert.main.cert_pem
  private_key_wo         = ephemeral.aws_secretsmanager_secret_version.main.secret_string
  private_key_wo_version = 1
}
