# Spoke 워크로드의 ICMP 수신 및 IPv4 송신 규칙
resource "aws_security_group" "main" {
  name        = "${var.spoke_name}-sec-group-${var.project_name}"
  description = "ICMP access from 10.0.0.0/8 and egress VPC"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Allow traffic from private networks"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = ["10.0.0.0/8"]
  }

  ingress {
    description = "Allow traffic from egress VPC"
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

  tags = {
    Name = "${var.spoke_name}-sec-group-${var.project_name}"
  }
}

# Systems Manager로 관리하는 Spoke EC2 인스턴스
resource "aws_instance" "main" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.workload.id
  vpc_security_group_ids = [aws_security_group.main.id]
  iam_instance_profile   = aws_iam_instance_profile.main.name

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
