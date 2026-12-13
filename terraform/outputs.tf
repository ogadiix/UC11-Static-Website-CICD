output "aws_region" {
  description = "AWS region for all regional resources."
  value       = var.aws_region
}

output "staging_bucket_name" {
  description = "Private Staging S3 bucket name."
  value       = aws_s3_bucket.staging.bucket
}

output "production_bucket_name" {
  description = "Private Production S3 bucket name."
  value       = aws_s3_bucket.production.bucket
}

output "artifacts_bucket_name" {
  description = "CodePipeline artifact S3 bucket name."
  value       = aws_s3_bucket.artifacts.bucket
}

output "staging_cloudfront_id" {
  description = "Staging CloudFront distribution ID."
  value       = aws_cloudfront_distribution.staging.id
}

output "staging_cloudfront_url" {
  description = "Live Staging HTTPS URL (default CloudFront domain)."
  value       = "https://${aws_cloudfront_distribution.staging.domain_name}"
}

output "production_cloudfront_id" {
  description = "Production CloudFront distribution ID."
  value       = aws_cloudfront_distribution.production.id
}

output "production_cloudfront_url" {
  description = "Live Production HTTPS URL (default CloudFront domain)."
  value       = "https://${aws_cloudfront_distribution.production.domain_name}"
}

output "codeconnections_arn" {
  description = "AWS CodeConnections ARN (complete GitHub OAuth handshake in AWS Console)."
  value       = aws_codestarconnections_connection.github.arn
}

output "codepipeline_name" {
  description = "CodePipeline name."
  value       = aws_codepipeline.uc11.name
}

output "codebuild_build_project_name" {
  description = "CodeBuild build project name."
  value       = aws_codebuild_project.build.name
}

output "cloudwatch_dashboard_name" {
  description = "CloudWatch dashboard name."
  value       = aws_cloudwatch_dashboard.uc11.dashboard_name
}
