# -----------------------------------------------------------------------------
# 워크로드 인스턴스 및 보안 그룹
# -----------------------------------------------------------------------------

# Spoke 인스턴스의 ICMP 수신 및 IPv4 송신 규칙
resource "aws_security_group" "main" {
  name        = "${var.spoke_name}-sec-group-${var.project_name}"
  description = "ICMP access from ${var.spoke_icmp_source_cidr} and egress VPC"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.spoke_name}-sec-group-${var.project_name}"
  }

  ingress {
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [var.spoke_icmp_source_cidr]
  }

  ingress {
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [var.egress_vpc_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Systems Manager와 TLS 검사 CA를 사용하는 Spoke EC2 인스턴스
resource "aws_instance" "main" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.workload.id
  vpc_security_group_ids = [aws_security_group.main.id]
  iam_instance_profile   = aws_iam_instance_profile.main.name

  # CA 인증서 설치 시점은 최초 부팅 시점, 기존 인스턴스는 별도 갱신
  user_data = "#cloud-config\n${yamlencode({
    ca_certs = { trusted = [var.firewall_ca_certificate_pem] }
  })}"

  tags = {
    Name = "${var.spoke_name}-${var.project_name}"
  }

  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    encrypted = true
  }
}
