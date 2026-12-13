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
  description = "Deployment environment label for variable-driven runs (staging or production)."
  type        = string
  default     = "staging"
}
