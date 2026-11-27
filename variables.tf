variable "name" {
  description = "Prefix for every resource name"
  type        = string
  default     = "ha-demo"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,20}$", var.name))
    error_message = "Use 3-21 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "dev or prod; prod turns on deletion protection and final DB snapshots"
  type        = string
  default     = "dev"
  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "region" {
  type    = string
  default = "ap-south-1" # Mumbai
}

variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "az_count" {
  type    = number
  default = 2
}

variable "single_nat_gateway" {
  description = "One shared NAT gateway (cheaper) instead of one per AZ"
  type        = bool
  default     = true
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "min_instances" {
  type    = number
  default = 2
}

variable "max_instances" {
  type    = number
  default = 4
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "db_multi_az" {
  type    = bool
  default = true
}

variable "alert_email" {
  type    = string
  default = ""
}

variable "alb_certificate_arn" {
  description = "ACM certificate (same region) to enable HTTPS on the ALB"
  type        = string
  default     = ""
}

variable "domain_name" {
  type    = string
  default = ""
}

variable "cloudfront_certificate_arn" {
  description = "ACM certificate in us-east-1 for domain_name"
  type        = string
  default     = ""
}

variable "route53_zone_id" {
  type    = string
  default = ""
}
