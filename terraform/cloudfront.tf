# ---------------------------------------------------------------------------
# CloudFront Distributions + Origin Access Control (OAC) for S3 REST Origins
# ---------------------------------------------------------------------------

resource "aws_cloudfront_origin_access_control" "staging" {
  name                              = "${local.name_prefix}-staging-oac"
  description                       = "OAC for UC11 Staging S3 REST origin"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_origin_access_control" "production" {
  name                              = "${local.name_prefix}-production-oac"
  description                       = "OAC for UC11 Production S3 REST origin"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

locals {
  # Managed CachingOptimized policy ID
  cloudfront_caching_optimized_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6"
}

resource "aws_cloudfront_distribution" "staging" {
  count               = var.enable_cloudfront ? 1 : 0
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "UC11 Staging Distribution (S3 REST + OAC)"
  default_root_object = "index.html"
  price_class         = var.cloudfront_price_class

  aliases = var.enable_custom_domain && var.staging_domain_name != "" ? [var.staging_domain_name] : []

  origin {
    domain_name              = aws_s3_bucket.staging.bucket_regional_domain_name
    origin_id                = "s3-staging-rest-origin"
    origin_access_control_id = aws_cloudfront_origin_access_control.staging.id
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "s3-staging-rest-origin"
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
    cache_policy_id        = local.cloudfront_caching_optimized_policy_id
  }

  custom_error_response {
    error_code            = 403
    response_code         = 200
    response_page_path    = "/index.html"
    error_caching_min_ttl = 10
  }

  custom_error_response {
    error_code            = 404
    response_code         = 404
    response_page_path    = "/index.html"
    error_caching_min_ttl = 10
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = !var.enable_custom_domain
    acm_certificate_arn            = var.enable_custom_domain ? aws_acm_certificate.site[0].arn : null
    ssl_support_method             = var.enable_custom_domain ? "sni-only" : null
    minimum_protocol_version       = var.enable_custom_domain ? "TLSv1.2_2021" : "TLSv1"
  }

  tags = {
    Name        = "${local.name_prefix}-staging-cf"
    Environment = "Staging"
  }
}

resource "aws_cloudfront_distribution" "production" {
  count               = var.enable_cloudfront ? 1 : 0
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "UC11 Production Distribution (S3 REST + OAC)"
  default_root_object = "index.html"
  price_class         = var.cloudfront_price_class

  aliases = var.enable_custom_domain && var.production_domain_name != "" ? [var.production_domain_name] : []

  origin {
    domain_name              = aws_s3_bucket.production.bucket_regional_domain_name
    origin_id                = "s3-production-rest-origin"
    origin_access_control_id = aws_cloudfront_origin_access_control.production.id
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "s3-production-rest-origin"
    viewer_protocol_policy = "redirect-to-https"
    compress               = true
    cache_policy_id        = local.cloudfront_caching_optimized_policy_id
  }

  custom_error_response {
    error_code            = 403
    response_code         = 200
    response_page_path    = "/index.html"
    error_caching_min_ttl = 10
  }

  custom_error_response {
    error_code            = 404
    response_code         = 404
    response_page_path    = "/index.html"
    error_caching_min_ttl = 10
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = !var.enable_custom_domain
    acm_certificate_arn            = var.enable_custom_domain ? aws_acm_certificate.site[0].arn : null
    ssl_support_method             = var.enable_custom_domain ? "sni-only" : null
    minimum_protocol_version       = var.enable_custom_domain ? "TLSv1.2_2021" : "TLSv1"
  }

  tags = {
    Name        = "${local.name_prefix}-production-cf"
    Environment = "Production"
  }
}
