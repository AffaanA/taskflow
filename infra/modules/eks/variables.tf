variable "name" {
  description = "Cluster name"
  type        = string
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version, e.g. 1.33"
  type        = string
}

variable "subnet_ids" {
  description = "Private subnets for the control plane ENIs and the nodes"
  type        = list(string)
}

variable "public_access_cidrs" {
  description = "Who may reach the public API endpoint (no default: decide per environment)"
  type        = list(string)
}

variable "admin_principal_arns" {
  description = "IAM roles that get cluster-admin through EKS access entries"
  type        = list(string)
}

variable "node_instance_types" {
  description = "Instance types for the node group (several improve spot availability)"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_capacity_type" {
  description = "ON_DEMAND or SPOT"
  type        = string
  default     = "ON_DEMAND"

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.node_capacity_type)
    error_message = "node_capacity_type must be ON_DEMAND or SPOT."
  }
}

variable "node_min" {
  description = "Minimum nodes"
  type        = number
  default     = 1
}

variable "node_desired" {
  description = "Desired nodes at creation"
  type        = number
  default     = 2
}

variable "node_max" {
  description = "Maximum nodes"
  type        = number
  default     = 3
}

variable "endpoint_public_access" {
  description = "Expose the API endpoint publicly (restricted by public_access_cidrs). Keep false outside dev."
  type        = bool
  default     = false
}
