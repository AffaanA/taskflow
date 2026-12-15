

variable "apply_environment" {
  description = "GitHub environment whose jobs may assume the apply role"
  type        = string
  default     = "infra-apply"
}
variable "github_owner" {
  description = "GitHub account that owns the repo (case-sensitive)"
  type        = string
  default     = "AffaanA"
}

variable "github_owner_id" {
  description = "Immutable numeric ID of the GitHub account"
  type        = string
  default     = "139920686"
}

variable "github_repo" {
  description = "Repository name (case-sensitive)"
  type        = string
  default     = "taskflow"
}

variable "github_repo_id" {
  description = "Immutable numeric ID of the repository"
  type        = string
  default     = "1488950786"
}
