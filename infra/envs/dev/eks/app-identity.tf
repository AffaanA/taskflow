# External Secrets Operator reads Secrets Manager on behalf of the apps.
# Its controller pod gets this role through EKS Pod Identity.

data "aws_db_instance" "taskflow" {
  db_instance_identifier = "taskflow-dev"
}

data "aws_secretsmanager_secret" "jwt" {
  name = "taskflow/dev/jwt-secret"
}

data "aws_iam_policy_document" "eso_assume" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]
    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eso" {
  name               = "taskflow-dev-external-secrets"
  description        = "External Secrets Operator: read the taskflow app secrets"
  assume_role_policy = data.aws_iam_policy_document.eso_assume.json
}

# Least privilege: exactly these two secrets, read-only
data "aws_iam_policy_document" "eso_read" {
  statement {
    actions = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [
      data.aws_db_instance.taskflow.master_user_secret[0].secret_arn,
      data.aws_secretsmanager_secret.jwt.arn,
    ]
  }
}

resource "aws_iam_role_policy" "eso_read" {
  name   = "read-taskflow-secrets"
  role   = aws_iam_role.eso.id
  policy = data.aws_iam_policy_document.eso_read.json
}

# The ESO Helm chart runs as service account "external-secrets" in namespace "external-secrets"
resource "aws_eks_pod_identity_association" "eso" {
  cluster_name    = module.eks.cluster_name
  namespace       = "external-secrets"
  service_account = "external-secrets"
  role_arn        = aws_iam_role.eso.arn
}
