# ---------------------------------------------------------------------------
# Optional ACM Certificate & Route 53 DNS Integration (us-east-1)
# Disabled by default (enable_custom_domain = false) when no domain is available.
# ---------------------------------------------------------------------------

resource "aws_acm_certificate" "site" {
  count = var.enable_custom_domain ? 1 : 0

  domain_name               = var.production_domain_name
  subject_alternative_names = var.staging_domain_name != "" ? [var.staging_domain_name] : []
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }

  tags = {
    Name        = "${local.name_prefix}-acm-cert"
    Environment = "Shared"
  }
}

resource "aws_route53_record" "acm_validation" {
  for_each = var.enable_custom_domain && var.route53_zone_id != "" ? {
    for dvo in aws_acm_certificate.site[0].domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  } : {}

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = var.route53_zone_id
}

resource "aws_acm_certificate_validation" "site" {
  count = var.enable_custom_domain && var.route53_zone_id != "" ? 1 : 0

  certificate_arn         = aws_acm_certificate.site[0].arn
  validation_record_fqdns = [for record in aws_route53_record.acm_validation : record.fqdn]
}

resource "aws_route53_record" "staging_alias" {
  count = var.enable_cloudfront && var.enable_custom_domain && var.route53_zone_id != "" && var.staging_domain_name != "" ? 1 : 0

  zone_id = var.route53_zone_id
  name    = var.staging_domain_name
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.staging[0].domain_name
    zone_id                = aws_cloudfront_distribution.staging[0].hosted_zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_record" "production_alias" {
  count = var.enable_cloudfront && var.enable_custom_domain && var.route53_zone_id != "" && var.production_domain_name != "" ? 1 : 0

  zone_id = var.route53_zone_id
  name    = var.production_domain_name
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.production[0].domain_name
    zone_id                = aws_cloudfront_distribution.production[0].hosted_zone_id
    evaluate_target_health = false
  }
}
