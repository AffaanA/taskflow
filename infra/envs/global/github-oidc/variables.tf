variable "github_repo" {
  description = "GitHub repository allowed to assume the roles, as owner/name"
  type        = string
  default     = "AffaanA/taskflow"
}

variable "apply_environment" {
  description = "GitHub environment whose jobs may assume the apply role"
  type        = string
  default     = "infra-apply"
}
