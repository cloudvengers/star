# -----------------------------------------------------------------------------
# Systems Manager 엔드포인트 및 접근 규칙
# -----------------------------------------------------------------------------

# 공유 Systems Manager 엔드포인트용 보안 그룹
resource "aws_security_group" "endpoint" {
  name        = "shared-services-endpoints-${var.project_name}"
  description = "HTTPS from the spokes to the shared Systems Manager endpoints"
  vpc_id      = aws_vpc.main.id

  lifecycle {
    create_before_destroy = true
  }
}

# Spoke CIDR에서 엔드포인트로 들어오는 HTTPS 허용
resource "aws_vpc_security_group_ingress_rule" "https" {
  for_each = var.spoke_cidrs

  security_group_id = aws_security_group.endpoint.id
  cidr_ipv4         = each.value
  ip_protocol       = "tcp"
  from_port         = 443
  to_port           = 443
}

# Systems Manager 서비스별 인터페이스 엔드포인트
resource "aws_vpc_endpoint" "ssm" {
  for_each = toset(["ssm", "ssmmessages", "ec2messages"])

  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${var.aws_region}.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.endpoint.id]
  security_group_ids  = [aws_security_group.endpoint.id]
  private_dns_enabled = true

  tags = {
    Name = "shared-${each.key}-${var.project_name}"
  }
}
