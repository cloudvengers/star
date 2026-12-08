# Spoke EC2 인스턴스용 IAM 역할
resource "aws_iam_role" "main" {
  name = "${var.spoke_name}-role-${var.project_name}"
  path = "/"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "${var.spoke_name}-role-${var.project_name}"
  }
}

# EC2 인스턴스의 Systems Manager 통신 권한
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.main.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# EC2 인스턴스와 IAM 역할을 연결하는 인스턴스 프로필
resource "aws_iam_instance_profile" "main" {
  name = "${var.spoke_name}-profile-${var.project_name}"
  path = "/"
  role = aws_iam_role.main.name
}
