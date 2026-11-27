variable "name" {
  type = string
}

variable "api_url" {
  description = "ALB DNS name linked from the page"
  type        = string
}

variable "domain_name" {
  description = "Optional custom domain (e.g. app.example.com); empty = *.cloudfront.net"
  type        = string
  default     = ""
}

variable "cloudfront_certificate_arn" {
  description = "ACM certificate in us-east-1 for domain_name"
  type        = string
  default     = ""
}
