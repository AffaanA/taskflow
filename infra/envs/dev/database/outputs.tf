output "endpoint" {
  value = module.postgres.endpoint
}

output "master_user_secret_arn" {
  value = module.postgres.master_user_secret_arn
}

output "jwt_secret_arn" {
  value = aws_secretsmanager_secret.jwt.arn
}
