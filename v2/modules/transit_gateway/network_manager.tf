# -----------------------------------------------------------------------------
# Network Manager 등록
# -----------------------------------------------------------------------------

# Transit Gateway 등록용 Network Manager 글로벌 네트워크
resource "aws_networkmanager_global_network" "main" {
  tags = {
    Name = "global-network-${var.project_name}"
  }
}

# 글로벌 네트워크에 Transit Gateway 등록
resource "aws_networkmanager_transit_gateway_registration" "main" {
  global_network_id   = aws_networkmanager_global_network.main.id
  transit_gateway_arn = aws_ec2_transit_gateway.main.arn
}
