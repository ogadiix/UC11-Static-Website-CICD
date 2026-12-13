variable "aws_region" {
  description = "Primary AWS region for all regional resources (S3, CodePipeline, CodeBuild, ACM, artifact bucket, and Terraform state). CloudFront and IAM are global."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project identifier used for resource naming and tagging."
  type        = string
  default     = "uc11-static-website-cicd"
}

variable "environment" {
  description = "Default environment tag for shared/multi-environment root deployments."
  type        = string
  default     = "shared"
}

variable "github_repo" {
  description = "GitHub repository in owner/repo format."
  type        = string
  default     = "ogadiix/UC11-Static-Website-CICD"
}

variable "github_branch" {
  description = "GitHub branch that triggers CodePipeline."
  type        = string
  default     = "develop"
}

variable "s3_force_destroy" {
  description = "Allow Terraform destroy to delete non-empty S3 buckets during final project cleanup."
  type        = bool
  default     = true
}

variable "cloudfront_price_class" {
  description = "CloudFront price class (PriceClass_100 is lowest cost)."
  type        = string
  default     = "PriceClass_100"
}

variable "enable_cloudfront" {
  description = "Enable CloudFront distributions and CloudFront-dependent bucket/IAM/alarm resources. Set false temporarily while AWS Support CloudFront verification is pending."
  type        = bool
  default     = false
}

variable "enable_custom_domain" {
  description = "Enable ACM certificate and custom domain aliases on CloudFront. Keep false until a domain is available."
  type        = bool
  default     = false
}

variable "staging_domain_name" {
  description = "Optional custom domain for staging CloudFront distribution (e.g. staging.example.com)."
  type        = string
  default     = ""
}

variable "production_domain_name" {
  description = "Optional custom domain for production CloudFront distribution (e.g. www.example.com)."
  type        = string
  default     = ""
}

variable "route53_zone_id" {
  description = "Optional Route 53 Hosted Zone ID for automated ACM DNS validation and alias records."
  type        = string
  default     = ""
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days for CodeBuild logs."
  type        = number
  default     = 14
}

variable "enable_sns_notifications" {
  description = "Enable optional SNS topic and email subscription for pipeline/alarm notifications."
  type        = bool
  default     = false
}

variable "alert_email" {
  description = "Optional email address for SNS notifications when enable_sns_notifications is true."
  type        = string
  default     = ""
}
