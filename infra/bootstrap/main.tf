provider "aws" {
  region = var.region

  # Every resource gets these tags automatically
  default_tags {
    tags = {
      Project   = "taskflow"
      Stack     = "bootstrap"
      ManagedBy = "terraform"
      Owner     = "affaan"
    }
  }
}

data "aws_caller_identity" "current" {}

# ---------------- Terraform state bucket ----------------
resource "aws_s3_bucket" "tf_state" {
  # Bucket names are global, so include the account ID and region to make it unique
  bucket = "taskflow-tfstate-${data.aws_caller_identity.current.account_id}-${var.region}"

  # Terraform refuses to destroy this bucket: losing state is a disaster
  lifecycle {
    prevent_destroy = true
  }
}

# Keep every version of the state file, so a bad change can be rolled back
resource "aws_s3_bucket_versioning" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt state at rest with KMS (AWS-managed key: no monthly key fee)
resource "aws_s3_bucket_server_side_encryption_configuration" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
    bucket_key_enabled = true # fewer KMS calls, lower cost
  }
}

# Block every form of public access
resource "aws_s3_bucket_public_access_block" "tf_state" {
  bucket                  = aws_s3_bucket.tf_state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Disable ACLs; access is controlled only by IAM policies
resource "aws_s3_bucket_ownership_controls" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Refuse any request that isn't over HTTPS
resource "aws_s3_bucket_policy" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "DenyInsecureTransport"
      Effect    = "Deny"
      Principal = "*"
      Action    = "s3:*"
      Resource = [
        aws_s3_bucket.tf_state.arn,
        "${aws_s3_bucket.tf_state.arn}/*",
      ]
      Condition = {
        Bool = { "aws:SecureTransport" = "false" }
      }
    }]
  })
  depends_on = [aws_s3_bucket_public_access_block.tf_state]
}

# Delete old state versions after 90 days, so storage doesn't grow forever
resource "aws_s3_bucket_lifecycle_configuration" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  rule {
    id     = "expire-old-state-versions"
    status = "Enabled"
    filter {}
    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }
  depends_on = [aws_s3_bucket_versioning.tf_state]
}
