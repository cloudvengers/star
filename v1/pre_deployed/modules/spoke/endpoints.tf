# Spoke 내부에서 HTTPS를 허용하는 엔드포인트 보안 그룹
resource "aws_security_group" "endpoints" {
  name        = "${var.spoke_name}-endpoints-sg-${var.project_name}"
  description = "Allow instances to get to SSM Systems Manager"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Allow HTTPS traffic from ${title(replace(var.spoke_name, "-", " "))} VPC for SSM access"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  tags = {
    Name = "${var.spoke_name}-endpoints-sg-${var.project_name}"
  }
}

# Spoke별 SSM 및 SSM Messages 인터페이스 엔드포인트
resource "aws_vpc_endpoint" "ssm" {
  for_each = toset(["ssm", "ssmmessages"])

  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${var.aws_region}.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = [aws_subnet.workload.id]
  security_group_ids  = [aws_security_group.endpoints.id]
  private_dns_enabled = true

  tags = {
    Name = "${var.spoke_name}-${each.key}-endpoint-${var.project_name}"
  }
}
