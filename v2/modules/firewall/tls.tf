# -----------------------------------------------------------------------------
# TLS 검사
# -----------------------------------------------------------------------------

# TLS 검사 대상 주소·포트와 인증서 검증 설정
resource "aws_networkfirewall_tls_inspection_configuration" "main" {
  name = "inspection-tls-${var.project_name}"

  tls_inspection_configuration {
    server_certificate_configuration {
      certificate_authority_arn = var.firewall_tls_inspection.certificate_authority_arn

      dynamic "server_certificate" {
        for_each = var.firewall_tls_inspection.server_certificate_arns
        content {
          resource_arn = server_certificate.value
        }
      }

      dynamic "check_certificate_revocation_status" {
        for_each = var.firewall_tls_inspection.revocation[*]
        content {
          revoked_status_action = check_certificate_revocation_status.value.revoked
          unknown_status_action = check_certificate_revocation_status.value.unknown
        }
      }

      dynamic "scope" {
        for_each = var.firewall_tls_inspection.scopes
        content {
          protocols = [6]

          dynamic "source" {
            for_each = scope.value.sources
            content {
              address_definition = source.value
            }
          }
          dynamic "destination" {
            for_each = scope.value.destinations
            content {
              address_definition = destination.value
            }
          }
          dynamic "source_ports" {
            for_each = scope.value.source_ports
            content {
              from_port = source_ports.value.from
              to_port   = source_ports.value.to
            }
          }
          dynamic "destination_ports" {
            for_each = scope.value.destination_ports
            content {
              from_port = destination_ports.value.from
              to_port   = destination_ports.value.to
            }
          }
        }
      }
    }
  }
}
