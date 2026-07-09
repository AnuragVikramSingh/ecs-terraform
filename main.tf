terraform {
  required_version = ">= 1.5"

  # NOTE: No backend is configured by default. This uses local state, which is suitable for
  # development and testing. For shared or production deployments, configure a remote backend
  # such as S3 with DynamoDB locking. Example:
  # backend "s3" {
  #   bucket         = "my-terraform-state"
  #   key            = "ecs-terraform/terraform.tfstate"
  #   region         = "us-east-1"
  #   dynamodb_table = "terraform-locks"
  #   encrypt        = true
  # }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = merge(
      {
        Project     = var.project_name
        Environment = var.environment
        ManagedBy   = "terraform"
      },
      var.tags
    )
  }
}

locals {
  # Default deletion protection to true for prod, false for other environments.
  # Can be explicitly overridden via var.enable_deletion_protection.
  enable_deletion_protection = var.enable_deletion_protection != null ? var.enable_deletion_protection : var.environment == "prod"
}

# --- Networking Module ---
module "networking" {
  source = "./modules/networking"

  project_name         = var.project_name
  environment          = var.environment
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones   = var.availability_zones
  log_retention_days   = var.log_retention_days
}

# --- Security Module ---
module "security" {
  source = "./modules/security"

  project_name   = var.project_name
  environment    = var.environment
  vpc_id         = module.networking.vpc_id
  container_port = var.container_port
}

# --- ALB Module ---
module "alb" {
  source = "./modules/alb"

  project_name               = var.project_name
  environment                = var.environment
  vpc_id                     = module.networking.vpc_id
  public_subnet_ids          = module.networking.public_subnet_ids
  alb_security_group_id      = module.security.alb_security_group_id
  container_port             = var.container_port
  health_check_path          = var.health_check_path
  enable_deletion_protection = local.enable_deletion_protection
}

# --- ECS Module ---
module "ecs" {
  source = "./modules/ecs"

  project_name              = var.project_name
  environment               = var.environment
  aws_region                = var.aws_region
  container_image           = var.container_image
  container_port            = var.container_port
  container_cpu             = var.container_cpu
  container_memory          = var.container_memory
  desired_count             = var.desired_count
  private_subnet_ids        = module.networking.private_subnet_ids
  ecs_security_group_id     = module.security.ecs_security_group_id
  target_group_arn          = module.alb.target_group_arn
  enable_container_insights = var.enable_container_insights
  log_retention_days        = var.log_retention_days
  secrets                   = var.secrets

  # Ensure the ALB listener is created before the ECS service registers
  # with the target group. Without this, the service may start before
  # the listener is ready to route traffic.
  depends_on = [module.alb]
}

# --- Monitoring Module ---
module "monitoring" {
  source = "./modules/monitoring"

  project_name            = var.project_name
  environment             = var.environment
  cluster_name            = module.ecs.cluster_name
  service_name            = module.ecs.service_name
  target_group_arn_suffix = module.alb.target_group_arn_suffix
  alb_arn_suffix          = module.alb.alb_arn_suffix
  alarm_sns_topic_arn     = var.alarm_sns_topic_arn
  min_capacity            = var.min_capacity
  max_capacity            = var.max_capacity
}
