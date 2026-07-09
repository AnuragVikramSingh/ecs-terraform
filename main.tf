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
