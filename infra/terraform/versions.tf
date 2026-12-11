terraform {
  required_version = ">= 1.11, < 2.0"
  # Supply the state bucket/key/region at init time (make tf-init).
  backend "s3" {}
  required_providers {
    cloudflare = { source = "cloudflare/cloudflare", version = "~> 5.30.0" }
    aws        = { source = "hashicorp/aws", version = "~> 6.0" }
  }
}

provider "aws" {
  region              = var.aws_region
  allowed_account_ids = [var.aws_account_id]
  default_tags {
    tags = { Project = var.project_name, Environment = var.environment, ManagedBy = "Terraform" }
  }
}

provider "cloudflare" {}
