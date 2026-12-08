# 출발지·목적지·프로토콜별 도달 가능성 분석 경로
resource "aws_ec2_network_insights_path" "network" {
  for_each = var.network_analysis_paths

  source           = var.analysis_endpoints[each.value.source]
  destination      = var.analysis_endpoints[each.value.destination]
  protocol         = each.value.protocol
  destination_port = each.value.destination_port

  tags = { Name = "${var.project_name}-${each.key}" }
}

# 경로별 도달 가능성 분석 및 예상 결과 대조
resource "aws_ec2_network_insights_analysis" "network" {
  for_each = var.network_analysis_paths

  network_insights_path_id = aws_ec2_network_insights_path.network[each.key].id

  lifecycle {
    postcondition {
      condition     = self.status == "succeeded" && self.path_found == each.value.expected_reachable
      error_message = "The static analysis must complete and match the expected reachability for ${each.key}."
    }
  }
}
