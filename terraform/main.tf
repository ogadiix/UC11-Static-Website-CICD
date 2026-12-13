terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Single AWS provider in us-east-1.
# Because primary regional resources (S3, CodePipeline, CodeBuild, ACM, artifact
# bucket, and Terraform state) all reside in us-east-1, no secondary ACM
# provider alias is required. CloudFront and IAM remain global services.
provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}
