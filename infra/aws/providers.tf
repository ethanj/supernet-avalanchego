# SuperNet AWS Provider Configuration

terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Optional: Configure remote state backend
  # backend "s3" {
  #   bucket = "supernet-terraform-state"
  #   key    = "devnet/terraform.tfstate"
  #   region = "us-west-2"
  #   
  #   # Enable state locking
  #   dynamodb_table = "supernet-terraform-locks"
  #   encrypt        = true
  # }
}

# Configure the AWS Provider
provider "aws" {
  region = var.region

  # Optional: Assume role for cross-account access
  # assume_role {
  #   role_arn = "arn:aws:iam::ACCOUNT-ID:role/SuperNetDeploymentRole"
  # }

  default_tags {
    tags = {
      Project     = "SuperNet"
      Environment = var.environment
      ManagedBy   = "Terraform"
      Repository  = "supernet-monorepo"
    }
  }
}
