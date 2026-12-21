terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # For a team, keep state in S3 with locking instead of on one laptop:
  # backend "s3" {
  #   bucket       = "my-terraform-state"
  #   key          = "launchpad/eks.tfstate"
  #   region       = "us-east-1"
  #   use_lockfile = true
  # }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = "launchpad"
      ManagedBy = "terraform"
    }
  }
}
