output "cluster_name" {
  value = module.eks.cluster_name
}
output "eso_role_arn" {
  value = aws_iam_role.eso.arn
}
