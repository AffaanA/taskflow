provider "aws" {
  region = "us-east-2"

  default_tags {
    tags = {
      Project     = "taskflow"
      Environment = "dev"
      Stack       = "database"
      ManagedBy   = "terraform"
      Owner       = "affaan"
    }
  }
}
