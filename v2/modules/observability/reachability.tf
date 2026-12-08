# -----------------------------------------------------------------------------
# 네트워크 도달 가능성 분석
# -----------------------------------------------------------------------------

# 출발지·목적지·프로토콜별 도달 가능성 분석 경로
resource "aws_ec2_network_insights_path" "network" {
  for_each = var.network_analysis_paths

  source           = var.analysis_endpoints[each.value.source]
  destination      = var.analysis_endpoints[each.value.destination]
  protocol         = each.value.protocol
  destination_port = each.value.destination_port

  tags = { Name = "${var.project_name}-${each.key}" }
}

# 지정한 경로의 도달 가능성 분석
resource "aws_ec2_network_insights_analysis" "network" {
  for_each = var.network_analysis_paths

  network_insights_path_id = aws_ec2_network_insights_path.network[each.key].id

  lifecycle {
    postcondition {
      condition     = self.status == "succeeded" && (each.value.expected_reachable || !self.path_found)
      error_message = "The static analysis must succeed and must not find a path expected to be blocked for ${each.key}."
    }
  }
}

# 예상 도달 가능성과 분석 결과 대조
check "network_reachability" {
  assert {
    condition = alltrue([
      for name, analysis in aws_ec2_network_insights_analysis.network :
      analysis.path_found == var.network_analysis_paths[name].expected_reachable
    ])
    error_message = "Unexpected reachability for ${join(", ", [for name, analysis in aws_ec2_network_insights_analysis.network : name if analysis.path_found != var.network_analysis_paths[name].expected_reachable])}. Check flow logs and live connectivity."
  }
}
