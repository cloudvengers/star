output "certificate_arn" {
  description = "ACM ARN of the TLS inspection CA certificate."
  value       = aws_acm_certificate.main.arn
}

output "certificate_pem" {
  description = "Public CA certificate trusted by the spoke instances."
  value       = tls_self_signed_cert.main.cert_pem
}
