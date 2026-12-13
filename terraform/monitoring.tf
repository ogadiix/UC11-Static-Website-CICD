# ---------------------------------------------------------------------------
# CloudWatch Logs, Dashboard, Alarms, and Optional SNS Notifications
# ---------------------------------------------------------------------------

resource "aws_cloudwatch_log_group" "codebuild_build" {
  name              = "/aws/codebuild/${local.name_prefix}-build"
  retention_in_days = var.log_retention_days

  tags = {
    Name        = "${local.name_prefix}-build-logs"
    Environment = "Shared"
  }
}

resource "aws_cloudwatch_log_group" "codebuild_invalidate" {
  name              = "/aws/codebuild/${local.name_prefix}-invalidate"
  retention_in_days = var.log_retention_days

  tags = {
    Name        = "${local.name_prefix}-invalidate-logs"
    Environment = "Shared"
  }
}

resource "aws_sns_topic" "alerts" {
  count = var.enable_sns_notifications ? 1 : 0
  name  = "${local.name_prefix}-alerts"

  tags = {
    Name        = "${local.name_prefix}-alerts"
    Environment = "Shared"
  }
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.enable_sns_notifications && var.alert_email != "" ? 1 : 0
  topic_arn = aws_sns_topic.alerts[0].arn
  protocol  = "email"
  endpoint  = var.alert_email
}

resource "aws_cloudwatch_metric_alarm" "codebuild_failure" {
  alarm_name          = "${local.name_prefix}-codebuild-failure"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "FailedBuilds"
  namespace           = "AWS/CodeBuild"
  period              = 300
  statistic           = "Sum"
  threshold           = 1
  alarm_description   = "Triggers when UC11 CodeBuild project fails a build."
  treat_missing_data  = "notBreaching"

  dimensions = {
    ProjectName = aws_codebuild_project.build.name
  }

  alarm_actions = var.enable_sns_notifications ? [aws_sns_topic.alerts[0].arn] : []

  tags = {
    Name        = "${local.name_prefix}-codebuild-failure-alarm"
    Environment = "Shared"
  }
}

resource "aws_cloudwatch_metric_alarm" "production_5xx" {
  count               = var.enable_cloudfront ? 1 : 0
  alarm_name          = "${local.name_prefix}-production-5xx"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "5xxErrorRate"
  namespace           = "AWS/CloudFront"
  period              = 300
  statistic           = "Average"
  threshold           = 1
  alarm_description   = "Triggers when Production CloudFront 5xx error rate exceeds 1%."
  treat_missing_data  = "notBreaching"

  dimensions = {
    DistributionId = aws_cloudfront_distribution.production[0].id
    Region         = "Global"
  }

  alarm_actions = var.enable_sns_notifications ? [aws_sns_topic.alerts[0].arn] : []

  tags = {
    Name        = "${local.name_prefix}-production-5xx-alarm"
    Environment = "Production"
  }
}

resource "aws_cloudwatch_dashboard" "uc11" {
  dashboard_name = "${local.name_prefix}-dashboard"

  dashboard_body = jsonencode({
    widgets = concat(
      [
        {
          type   = "metric"
          x      = 0
          y      = 0
          width  = 12
          height = 6
          properties = {
            title  = "CodeBuild Succeeded vs Failed Builds"
            region = var.aws_region
            stat   = "Sum"
            period = 300
            metrics = [
              ["AWS/CodeBuild", "SucceededBuilds", "ProjectName", aws_codebuild_project.build.name],
              [".", "FailedBuilds", ".", "."]
            ]
          }
        }
      ],
      var.enable_cloudfront ? [
        {
          type   = "metric"
          x      = 12
          y      = 0
          width  = 12
          height = 6
          properties = {
            title  = "CloudFront Requests (Staging vs Production)"
            region = "us-east-1"
            stat   = "Sum"
            period = 300
            metrics = [
              ["AWS/CloudFront", "Requests", "DistributionId", aws_cloudfront_distribution.staging[0].id, "Region", "Global"],
              [".", ".", ".", aws_cloudfront_distribution.production[0].id, ".", "."]
            ]
          }
        },
        {
          type   = "metric"
          x      = 0
          y      = 6
          width  = 24
          height = 6
          properties = {
            title  = "CloudFront Error Rates (4xx / 5xx)"
            region = "us-east-1"
            stat   = "Average"
            period = 300
            metrics = [
              ["AWS/CloudFront", "4xxErrorRate", "DistributionId", aws_cloudfront_distribution.staging[0].id, "Region", "Global"],
              [".", "5xxErrorRate", ".", aws_cloudfront_distribution.staging[0].id, ".", "."],
              [".", "4xxErrorRate", ".", aws_cloudfront_distribution.production[0].id, ".", "."],
              [".", "5xxErrorRate", ".", aws_cloudfront_distribution.production[0].id, ".", "."]
            ]
          }
        }
      ] : []
    )
  })
}
