# AWS Load Balancer Controller: turns Kubernetes Ingress objects into ALBs.
# The policy is AWS's official one for this controller version (policies/*.json).

resource "aws_iam_policy" "lbc" {
  name        = "taskflow-dev-aws-load-balancer-controller"
  description = "Official AWS Load Balancer Controller policy"
  policy      = file("${path.module}/policies/aws-load-balancer-controller.json")
}

data "aws_iam_policy_document" "lbc_assume" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]
    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lbc" {
  name               = "taskflow-dev-aws-load-balancer-controller"
  assume_role_policy = data.aws_iam_policy_document.lbc_assume.json
}

resource "aws_iam_role_policy_attachment" "lbc" {
  role       = aws_iam_role.lbc.name
  policy_arn = aws_iam_policy.lbc.arn
}

resource "aws_eks_pod_identity_association" "lbc" {
  cluster_name    = module.eks.cluster_name
  namespace       = "kube-system"
  service_account = "aws-load-balancer-controller"
  role_arn        = aws_iam_role.lbc.arn
}
