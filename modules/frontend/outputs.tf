output "cloudfront_domain" {
  value = aws_cloudfront_distribution.site.domain_name
}

output "cloudfront_zone_id" {
  value = aws_cloudfront_distribution.site.hosted_zone_id
}

output "bucket" {
  value = aws_s3_bucket.site.id
}
