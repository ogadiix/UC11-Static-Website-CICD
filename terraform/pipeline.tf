# ---------------------------------------------------------------------------
# CI/CD: CodeConnections (GitHub), CodeBuild, and 7-Stage CodePipeline
# ---------------------------------------------------------------------------

resource "aws_codestarconnections_connection" "github" {
  name          = "uc11-github-conn"
  provider_type = "GitHub"

  tags = {
    Name        = "${local.name_prefix}-github-connection"
    Environment = "Shared"
  }
}

resource "aws_codebuild_project" "build" {
  name          = "${local.name_prefix}-build"
  description   = "Install dependencies, lint, test, and build minified UC11 static website artifact"
  service_role  = aws_iam_role.codebuild.arn
  build_timeout = 10

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
  }

  logs_config {
    cloudwatch_logs {
      group_name  = aws_cloudwatch_log_group.codebuild_build.name
      stream_name = "build"
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = "buildspec.yml"
  }

  tags = {
    Name        = "${local.name_prefix}-build"
    Environment = "Shared"
  }
}

resource "aws_codebuild_project" "invalidate" {
  name          = "${local.name_prefix}-invalidate"
  description   = "Invalidate CloudFront cache for staging or production distribution"
  service_role  = aws_iam_role.codebuild.arn
  build_timeout = 10

  artifacts {
    type = "CODEPIPELINE"
  }

  environment {
    compute_type                = "BUILD_GENERAL1_SMALL"
    image                       = "aws/codebuild/standard:7.0"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = "CODEBUILD"
  }

  logs_config {
    cloudwatch_logs {
      group_name  = aws_cloudwatch_log_group.codebuild_invalidate.name
      stream_name = "invalidation"
    }
  }

  source {
    type      = "CODEPIPELINE"
    buildspec = <<-EOT
      version: 0.2
      phases:
        build:
          commands:
            - |
              set -e
              if [ "$DISTRIBUTION_ID" = "PENDING_CLOUDFRONT_VERIFICATION" ]; then
                echo "TEMPORARY SKIP: CloudFront distribution not yet provisioned (AWS Support Case 179716521100392). Cache invalidation skipped; NOT a live invalidation."
              else
                echo "Invalidating CloudFront distribution $DISTRIBUTION_ID"
                INVALIDATION_ID=$(aws cloudfront create-invalidation --distribution-id "$DISTRIBUTION_ID" --paths "/*" --query 'Invalidation.Id' --output text)
                echo "Created invalidation $INVALIDATION_ID; waiting for completion..."
                aws cloudfront wait invalidation-completed --distribution-id "$DISTRIBUTION_ID" --id "$INVALIDATION_ID"
                echo "CloudFront invalidation $INVALIDATION_ID completed."
              fi
    EOT
  }

  tags = {
    Name        = "${local.name_prefix}-invalidate"
    Environment = "Shared"
  }
}

resource "aws_codepipeline" "uc11" {
  name          = "${local.name_prefix}-pipeline"
  role_arn      = aws_iam_role.codepipeline.arn
  pipeline_type = "V2"

  artifact_store {
    location = aws_s3_bucket.artifacts.bucket
    type     = "S3"
  }

  # Stage 1: Source (GitHub via AWS CodeConnections)
  stage {
    name = "Source"

    action {
      name             = "GitHub_Source"
      category         = "Source"
      owner            = "AWS"
      provider         = "CodeStarSourceConnection"
      version          = "1"
      output_artifacts = ["SourceArtifact"]

      configuration = {
        ConnectionArn        = aws_codestarconnections_connection.github.arn
        FullRepositoryId     = var.github_repo
        BranchName           = var.github_branch
        OutputArtifactFormat = "CODE_ZIP"
      }
    }
  }

  # Stage 2: Build (npm ci, lint, audit, build + minify into single immutable artifact)
  stage {
    name = "Build"

    action {
      name             = "Build_And_Minify"
      category         = "Build"
      owner            = "AWS"
      provider         = "CodeBuild"
      version          = "1"
      input_artifacts  = ["SourceArtifact"]
      output_artifacts = ["BuildArtifact"]

      configuration = {
        ProjectName = aws_codebuild_project.build.name
      }
    }
  }

  # Stage 3: Staging Deployment (Private Staging S3 Bucket)
  stage {
    name = "StagingDeploy"

    action {
      name            = "Deploy_To_Staging_S3"
      category        = "Deploy"
      owner           = "AWS"
      provider        = "S3"
      version         = "1"
      input_artifacts = ["BuildArtifact"]

      configuration = {
        BucketName = aws_s3_bucket.staging.bucket
        Extract    = "true"
      }
    }
  }

  # Stage 4: Staging CloudFront Cache Invalidation
  stage {
    name = "StagingInvalidation"

    action {
      name            = "Invalidate_Staging_CloudFront"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      version         = "1"
      input_artifacts = ["BuildArtifact"]

      configuration = {
        ProjectName = aws_codebuild_project.invalidate.name
        EnvironmentVariables = jsonencode([
          {
            name  = "DISTRIBUTION_ID"
            value = var.enable_cloudfront ? aws_cloudfront_distribution.staging[0].id : "PENDING_CLOUDFRONT_VERIFICATION"
            type  = "PLAINTEXT"
          }
        ])
      }
    }
  }

  # Stage 5: Manual Approval Gate
  stage {
    name = "ManualApproval"

    action {
      name     = "Approve_Production_Release"
      category = "Approval"
      owner    = "AWS"
      provider = "Manual"
      version  = "1"

      configuration = merge(
        {
          CustomData = "Verify the Staging deployment before approving Production deployment."
        },
        var.enable_cloudfront ? { ExternalEntityLink = "https://${aws_cloudfront_distribution.staging[0].domain_name}" } : {},
        var.enable_sns_notifications ? { NotificationArn = aws_sns_topic.alerts[0].arn } : {}
      )
    }
  }

  # Stage 6: Production Deployment (Same immutable BuildArtifact -> Production S3)
  stage {
    name = "ProductionDeploy"

    action {
      name            = "Deploy_To_Production_S3"
      category        = "Deploy"
      owner           = "AWS"
      provider        = "S3"
      version         = "1"
      input_artifacts = ["BuildArtifact"]

      configuration = {
        BucketName = aws_s3_bucket.production.bucket
        Extract    = "true"
      }
    }
  }

  # Stage 7: Production CloudFront Cache Invalidation
  stage {
    name = "ProductionInvalidation"

    action {
      name            = "Invalidate_Production_CloudFront"
      category        = "Build"
      owner           = "AWS"
      provider        = "CodeBuild"
      version         = "1"
      input_artifacts = ["BuildArtifact"]

      configuration = {
        ProjectName = aws_codebuild_project.invalidate.name
        EnvironmentVariables = jsonencode([
          {
            name  = "DISTRIBUTION_ID"
            value = var.enable_cloudfront ? aws_cloudfront_distribution.production[0].id : "PENDING_CLOUDFRONT_VERIFICATION"
            type  = "PLAINTEXT"
          }
        ])
      }
    }
  }

  tags = {
    Name        = "${local.name_prefix}-pipeline"
    Environment = "Shared"
  }
}
