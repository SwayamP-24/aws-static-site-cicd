variable "domain_name" {
  type        = string
  default     = ""
  description = "Custom domain such as www.example.com. Empty keeps the default CloudFront URL."
}

variable "hosted_zone_id" {
  type        = string
  default     = ""
  description = "Route 53 hosted zone ID. Leave empty if DNS is managed elsewhere."
}

variable "certificate_validated" {
  type        = bool
  default     = false
  description = "Set true after adding the ACM validation record at an external DNS provider."
}

locals {
  use_domain  = var.domain_name != ""
  use_route53 = local.use_domain && var.hosted_zone_id != ""
  attach_cert = length(aws_acm_certificate_validation.site) > 0
}

resource "aws_acm_certificate" "site" {
  count             = local.use_domain ? 1 : 0
  domain_name       = var.domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "validation" {
  for_each = local.use_route53 ? {
    for o in aws_acm_certificate.site[0].domain_validation_options : o.domain_name => {
      name   = o.resource_record_name
      type   = o.resource_record_type
      record = o.resource_record_value
    }
  } : {}

  zone_id         = var.hosted_zone_id
  name            = each.value.name
  type            = each.value.type
  records         = [each.value.record]
  ttl             = 60
  allow_overwrite = true
}

resource "aws_acm_certificate_validation" "site" {
  count                   = local.use_domain && (local.use_route53 || var.certificate_validated) ? 1 : 0
  certificate_arn         = aws_acm_certificate.site[0].arn
  validation_record_fqdns = local.use_route53 ? [for r in aws_route53_record.validation : r.fqdn] : null
}

resource "aws_route53_record" "site" {
  count   = local.use_route53 ? 1 : 0
  zone_id = var.hosted_zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.site.domain_name
    zone_id                = aws_cloudfront_distribution.site.hosted_zone_id
    evaluate_target_health = false
  }
}

output "acm_validation_records" {
  description = "Add these at your DNS provider if you are not using Route 53."
  value = local.use_domain ? [
    for o in aws_acm_certificate.site[0].domain_validation_options : {
      name  = o.resource_record_name
      type  = o.resource_record_type
      value = o.resource_record_value
    }
  ] : []
}

output "dns_target" {
  description = "Point your domain (CNAME or ALIAS) at this."
  value       = aws_cloudfront_distribution.site.domain_name
}