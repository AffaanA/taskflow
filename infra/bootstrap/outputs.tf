output "state_bucket_name" {
  description = "Use this bucket in the backend config of every other stack"
  value       = aws_s3_bucket.tf_state.bucket
}
