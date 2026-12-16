variable "kubernetes_version" {
  description = "EKS Kubernetes version"
  type        = string
}

variable "sso_admin_role_arn" {
  description = "IAM role behind your SSO login, for kubectl access"
  type        = string
}

variable "public_access_cidrs" {
  description = "IPs allowed to reach the cluster API"
  type        = list(string)
}
