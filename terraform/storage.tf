# ---------------------------------------------------------------------------
# Private S3 Buckets: Staging, Production, and Pipeline Artifacts
# ---------------------------------------------------------------------------

resource "aws_s3_bucket" "staging" {
  bucket        = "${local.name_prefix}-staging-${local.account_id}"
  force_destroy = var.s3_force_destroy

  tags = {
    Name        = "${local.name_prefix}-staging"
    Environment = "Staging"
  }
}

resource "aws_s3_bucket" "production" {
  bucket        = "${local.name_prefix}-production-${local.account_id}"
  force_destroy = var.s3_force_destroy

  tags = {
    Name        = "${local.name_prefix}-production"
    Environment = "Production"
  }
}

resource "aws_s3_bucket" "artifacts" {
  bucket        = "${local.name_prefix}-artifacts-${local.account_id}"
  force_destroy = var.s3_force_destroy

  tags = {
    Name        = "${local.name_prefix}-artifacts"
    Environment = "Shared"
  }
}

locals {
  managed_buckets = {
    staging    = aws_s3_bucket.staging.id
    production = aws_s3_bucket.production.id
    artifacts  = aws_s3_bucket.artifacts.id
  }
}

# Block all public access on every bucket
resource "aws_s3_bucket_public_access_block" "this" {
  for_each = local.managed_buckets
  bucket   = each.value

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Server-side encryption (SSE-S3 AES256)
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  for_each = local.managed_buckets
  bucket   = each.value

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Versioning enabled for recovery and rollback support
resource "aws_s3_bucket_versioning" "this" {
  for_each = local.managed_buckets
  bucket   = each.value

  versioning_configuration {
    status = "Enabled"
  }
}

# Lifecycle rules to control old version and incomplete upload storage costs
resource "aws_s3_bucket_lifecycle_configuration" "this" {
  for_each = local.managed_buckets
  bucket   = each.value

  depends_on = [aws_s3_bucket_versioning.this]

  rule {
    id     = "cleanup-noncurrent-and-multipart"
    status = "Enabled"

    filter {}

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }

    noncurrent_version_expiration {
      noncurrent_days = 30
    }
  }
}

# Restrictive S3 bucket policies: allow GetObject ONLY from matching CloudFront OAC
# and deny non-HTTPS (insecure transport) requests.
data "aws_iam_policy_document" "staging_bucket_policy" {
  count = var.enable_cloudfront ? 1 : 0

  statement {
    sid     = "AllowCloudFrontStagingOAC"
    effect  = "Allow"
    actions = ["s3:GetObject"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    resources = ["${aws_s3_bucket.staging.arn}/*"]

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.staging[0].arn]
    }
  }

  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    resources = [
      aws_s3_bucket.staging.arn,
      "${aws_s3_bucket.staging.arn}/*"
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "staging" {
  count  = var.enable_cloudfront ? 1 : 0
  bucket = aws_s3_bucket.staging.id
  policy = data.aws_iam_policy_document.staging_bucket_policy[0].json

  depends_on = [aws_s3_bucket_public_access_block.this]
}

data "aws_iam_policy_document" "production_bucket_policy" {
  count = var.enable_cloudfront ? 1 : 0

  statement {
    sid     = "AllowCloudFrontProductionOAC"
    effect  = "Allow"
    actions = ["s3:GetObject"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    resources = ["${aws_s3_bucket.production.arn}/*"]

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.production[0].arn]
    }
  }

  statement {
    sid     = "DenyInsecureTransport"
    effect  = "Deny"
    actions = ["s3:*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    resources = [
      aws_s3_bucket.production.arn,
      "${aws_s3_bucket.production.arn}/*"
    ]

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "production" {
  count  = var.enable_cloudfront ? 1 : 0
  bucket = aws_s3_bucket.production.id
  policy = data.aws_iam_policy_document.production_bucket_policy[0].json

  depends_on = [aws_s3_bucket_public_access_block.this]
}
