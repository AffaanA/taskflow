# Generated during the run, never written to state or plan files
ephemeral "random_password" "jwt" {
  length  = 64
  special = false
}

resource "aws_secretsmanager_secret" "jwt" {
  name                    = "taskflow/dev/jwt-secret"
  description             = "JWT signing key for the taskflow API"
  recovery_window_in_days = 7
}

# Write-only: the value is sent to AWS once and never stored by Terraform.
# To rotate the key, bump secret_string_wo_version.
resource "aws_secretsmanager_secret_version" "jwt" {
  secret_id                = aws_secretsmanager_secret.jwt.id
  secret_string_wo         = ephemeral.random_password.jwt.result
  secret_string_wo_version = 1
}
