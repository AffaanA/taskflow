provider "aws" {
  region = "us-east-2"

  default_tags {
    tags = {
      Project     = "taskflow"
      Environment = "global"
      Stack       = "github-oidc"
      ManagedBy   = "terraform"
      Owner       = "affaan"
    }
  }
}
