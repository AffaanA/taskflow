provider "aws" {
  region = "us-east-2"

  default_tags {
    tags = {
      Project     = "taskflow"
      Environment = "dev"
      Stack       = "network"
      ManagedBy   = "terraform"
      Owner       = "affaan"
    }
  }
}
