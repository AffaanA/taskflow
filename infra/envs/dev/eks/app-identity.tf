# The database, found by its identifier (works even while it's stopped)
data "aws_db_instance" "taskflow" {
  db_instance_identifier = "taskflow-dev"
}

# Only EKS Pod Identity may assume this role
data "aws_iam_policy_document" "api_assume" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]
    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "api" {
  name               = "taskflow-dev-api"
  description        = "Identity of the taskflow API pods"
  assume_role_policy = data.aws_iam_policy_document.api_assume.json
}

# Least privilege: read ONE secret, nothing else in the account
data "aws_iam_policy_document" "api_secret" {
  statement {
    actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [data.aws_db_instance.taskflow.master_user_secret[0].secret_arn]
  }
}

resource "aws_iam_role_policy" "api_secret" {
  name   = "read-db-secret"
  role   = aws_iam_role.api.id
  policy = data.aws_iam_policy_document.api_secret.json
}

# The link: pods in namespace "taskflow" running as service account "taskflow-api" get this role
resource "aws_eks_pod_identity_association" "api" {
  cluster_name    = module.eks.cluster_name
  namespace       = "taskflow"
  service_account = "taskflow-api"
  role_arn        = aws_iam_role.api.arn
}
