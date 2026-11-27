terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.70"
    }
  }

  # For team use, keep state in S3 with locking (see README). Local state is
  # fine for a single person running a demo and destroying it the same day.
  # backend "s3" {
  #   bucket       = "my-tf-state-bucket"
  #   key          = "aws-ha-terraform/terraform.tfstate"
  #   region       = "ap-south-1"
  #   use_lockfile = true
  #   encrypt      = true
  # }
}

provider "aws" {
  region = var.region
  default_tags {
    tags = {
      Project     = var.name
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

module "network" {
  source             = "./modules/network"
  name               = var.name
  cidr               = var.vpc_cidr
  az_count           = var.az_count
  single_nat_gateway = var.single_nat_gateway
}

module "app" {
  source              = "./modules/app"
  name                = var.name
  vpc_id              = module.network.vpc_id
  public_subnet_ids   = module.network.public_subnet_ids
  app_subnet_ids      = module.network.app_subnet_ids
  instance_type       = var.instance_type
  min_size            = var.min_instances
  max_size            = var.max_instances
  certificate_arn     = var.alb_certificate_arn
  db_host             = module.database.address
  deletion_protection = var.environment == "prod"
}

module "database" {
  source                = "./modules/database"
  name                  = var.name
  vpc_id                = module.network.vpc_id
  data_subnet_ids       = module.network.data_subnet_ids
  app_security_group_id = module.app.app_security_group_id
  instance_class        = var.db_instance_class
  multi_az              = var.db_multi_az
  deletion_protection   = var.environment == "prod"
}

module "frontend" {
  source                     = "./modules/frontend"
  name                       = var.name
  api_url                    = module.app.alb_dns_name
  domain_name                = var.domain_name
  cloudfront_certificate_arn = var.cloudfront_certificate_arn
}

module "monitoring" {
  source                  = "./modules/monitoring"
  name                    = var.name
  region                  = var.region
  alert_email             = var.alert_email
  alb_arn_suffix          = module.app.alb_arn_suffix
  target_group_arn_suffix = module.app.target_group_arn_suffix
  asg_name                = module.app.asg_name
  db_identifier           = module.database.identifier
}

# Optional DNS: point the custom domain at CloudFront when a hosted zone is given.
resource "aws_route53_record" "site" {
  count   = var.route53_zone_id != "" && var.domain_name != "" ? 1 : 0
  zone_id = var.route53_zone_id
  name    = var.domain_name
  type    = "A"
  alias {
    name                   = module.frontend.cloudfront_domain
    zone_id                = module.frontend.cloudfront_zone_id
    evaluate_target_health = false
  }
}
