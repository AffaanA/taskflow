variable "name" {
  description = "Identifier for the DB instance and its related resources"
  type        = string
}

variable "vpc_id" {
  description = "VPC the database lives in"
  type        = string
}

variable "subnet_ids" {
  description = "Private subnets for the DB subnet group (at least 2 AZs)"
  type        = list(string)
}

variable "allowed_security_group_ids" {
  description = "Security groups allowed to connect on 5432"
  type        = list(string)
  default     = []
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to connect on 5432"
  type        = list(string)
  default     = []
}

variable "engine_version" {
  description = "PostgreSQL major version"
  type        = string
  default     = "17"
}

variable "instance_class" {
  description = "DB instance size"
  type        = string
  default     = "db.t4g.micro"
}

variable "allocated_storage" {
  description = "Initial storage in GB"
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Storage autoscaling ceiling in GB"
  type        = number
  default     = 50
}

variable "db_name" {
  description = "Name of the initial database"
  type        = string
  default     = "taskflow"
}

variable "username" {
  description = "Master username (the password is generated and kept in Secrets Manager)"
  type        = string
  default     = "taskflow_admin"
}

variable "multi_az" {
  description = "Standby copy in a second AZ (doubles the cost)"
  type        = bool
  default     = false
}

variable "backup_retention_days" {
  description = "Days of automated backups to keep"
  type        = number
  default     = 7
}

variable "deletion_protection" {
  description = "Block deleting the instance (keep true outside dev)"
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip the snapshot on delete (only for throwaway environments)"
  type        = bool
  default     = false
}
