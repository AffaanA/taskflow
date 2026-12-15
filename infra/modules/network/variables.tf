variable "name" {
  description = "Prefix for resource names, e.g. taskflow-dev"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr must be a valid CIDR block, e.g. 10.10.0.0/16."
  }
}

variable "az_count" {
  description = "How many availability zones to spread subnets across"
  type        = number
  default     = 2
}

variable "enable_nat_gateway" {
  description = "Create a NAT gateway so private subnets can reach the internet (~$32/month)"
  type        = bool
  default     = false
}
