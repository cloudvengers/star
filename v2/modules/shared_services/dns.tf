# -----------------------------------------------------------------------------
# Spoke용 사설 DNS
# -----------------------------------------------------------------------------

# 공유 엔드포인트의 사설 DNS용 Route 53 프로필
resource "aws_route53profiles_profile" "ssm" {
  name = "ssm-${var.project_name}"
}

# 서비스별 엔드포인트와 Route 53 프로필 연결
resource "aws_route53profiles_resource_association" "ssm" {
  for_each = aws_vpc_endpoint.ssm

  name         = "${each.key}-${var.project_name}"
  profile_id   = aws_route53profiles_profile.ssm.id
  resource_arn = each.value.arn
}

# Spoke VPC에 공유 엔드포인트 DNS 프로필 적용
resource "aws_route53profiles_association" "spoke" {
  for_each = var.spoke_vpc_ids

  name        = "${each.key}-${var.project_name}"
  profile_id  = aws_route53profiles_profile.ssm.id
  resource_id = each.value
}
