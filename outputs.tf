output "app_url" {
  description = "Application behind the load balancer"
  value       = "http://${module.app.alb_dns_name}"
}

output "frontend_url" {
  description = "Static frontend on CloudFront"
  value       = "https://${var.domain_name != "" ? var.domain_name : module.frontend.cloudfront_domain}"
}

output "db_endpoint" {
  description = "Private PostgreSQL endpoint (reachable only from the app tier)"
  value       = module.database.address
}

output "db_secret_arn" {
  description = "Secrets Manager secret holding the generated DB password"
  value       = module.database.master_secret_arn
}

output "asg_name" {
  value = module.app.asg_name
}

output "alerts_topic_arn" {
  value = module.monitoring.sns_topic_arn
}
