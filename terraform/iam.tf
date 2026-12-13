# ---------------------------------------------------------------------------
# Least-Privilege IAM Roles & Policies for CodePipeline and CodeBuild
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "codepipeline_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["codepipeline.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "codepipeline" {
  name               = "${local.name_prefix}-codepipeline-role"
  assume_role_policy = data.aws_iam_policy_document.codepipeline_assume.json

  tags = {
    Name        = "${local.name_prefix}-codepipeline-role"
    Environment = "Shared"
  }
}

data "aws_iam_policy_document" "codepipeline_policy" {
  statement {
    sid     = "AllowCodeConnectionsSource"
    effect  = "Allow"
    actions = ["codestar-connections:UseConnection"]
    resources = [
      aws_codestarconnections_connection.github.arn
    ]
  }

  statement {
    sid    = "AllowArtifactBucketAccess"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:GetObjectVersion",
      "s3:GetBucketVersioning",
      "s3:PutObject",
      "s3:PutObjectAcl"
    ]
    resources = [
      aws_s3_bucket.artifacts.arn,
      "${aws_s3_bucket.artifacts.arn}/*"
    ]
  }

  statement {
    sid    = "AllowStagingAndProdDeploy"
    effect = "Allow"
    actions = [
      "s3:PutObject",
      "s3:PutObjectAcl",
      "s3:DeleteObject",
      "s3:ListBucket"
    ]
    resources = [
      aws_s3_bucket.staging.arn,
      "${aws_s3_bucket.staging.arn}/*",
      aws_s3_bucket.production.arn,
      "${aws_s3_bucket.production.arn}/*"
    ]
  }

  statement {
    sid    = "AllowCodeBuildActions"
    effect = "Allow"
    actions = [
      "codebuild:BatchGetBuilds",
      "codebuild:StartBuild"
    ]
    resources = [
      aws_codebuild_project.build.arn,
      aws_codebuild_project.invalidate.arn
    ]
  }

  dynamic "statement" {
    for_each = var.enable_sns_notifications ? [1] : []
    content {
      sid       = "AllowManualApprovalSNS"
      effect    = "Allow"
      actions   = ["sns:Publish"]
      resources = [aws_sns_topic.alerts[0].arn]
    }
  }
}

resource "aws_iam_role_policy" "codepipeline" {
  name   = "${local.name_prefix}-codepipeline-policy"
  role   = aws_iam_role.codepipeline.id
  policy = data.aws_iam_policy_document.codepipeline_policy.json
}

# ---------------------------------------------------------------------------
# CodeBuild Service Role (Build + Minify + CloudFront Invalidation)
# ---------------------------------------------------------------------------

data "aws_iam_policy_document" "codebuild_assume" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["codebuild.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "codebuild" {
  name               = "${local.name_prefix}-codebuild-role"
  assume_role_policy = data.aws_iam_policy_document.codebuild_assume.json

  tags = {
    Name        = "${local.name_prefix}-codebuild-role"
    Environment = "Shared"
  }
}

data "aws_iam_policy_document" "codebuild_policy" {
  statement {
    sid    = "AllowCloudWatchLogs"
    effect = "Allow"
    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents"
    ]
    resources = [
      aws_cloudwatch_log_group.codebuild_build.arn,
      "${aws_cloudwatch_log_group.codebuild_build.arn}:*",
      aws_cloudwatch_log_group.codebuild_invalidate.arn,
      "${aws_cloudwatch_log_group.codebuild_invalidate.arn}:*"
    ]
  }

  statement {
    sid    = "AllowArtifactBucketRW"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:GetObjectVersion",
      "s3:PutObject",
      "s3:GetBucketAcl",
      "s3:GetBucketLocation"
    ]
    resources = [
      aws_s3_bucket.artifacts.arn,
      "${aws_s3_bucket.artifacts.arn}/*"
    ]
  }

  dynamic "statement" {
    for_each = var.enable_cloudfront ? [1] : []
    content {
      sid    = "AllowCloudFrontInvalidationOnlyOnProjectDistributions"
      effect = "Allow"
      actions = [
        "cloudfront:CreateInvalidation",
        "cloudfront:GetInvalidation"
      ]
      resources = [
        aws_cloudfront_distribution.staging[0].arn,
        aws_cloudfront_distribution.production[0].arn
      ]
    }
  }
}

resource "aws_iam_role_policy" "codebuild" {
  name   = "${local.name_prefix}-codebuild-policy"
  role   = aws_iam_role.codebuild.id
  policy = data.aws_iam_policy_document.codebuild_policy.json
}
