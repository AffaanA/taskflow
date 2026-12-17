terraform {
  required_version = ">= 1.16.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
  }

  backend "s3" {
    bucket       = "taskflow-tfstate-927725693503-us-east-2"
    key          = "dev/database/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true # S3 native locking, no DynamoDB needed
  }
}
