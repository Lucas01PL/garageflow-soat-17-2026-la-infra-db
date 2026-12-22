variable "identifier" {
  description = "Unique lowercase RDS DB instance identifier."
  type        = string

  validation {
    condition     = length(var.identifier) >= 1 && length(var.identifier) <= 63 && can(regex("^[a-z][a-z0-9-]*[a-z0-9]$", var.identifier))
    error_message = "The RDS identifier must be 1-63 lowercase letters, numbers, or hyphens, start with a letter, and end with a letter or number."
  }
}

variable "vpc_id" {
  description = "ID of the VPC created and owned by the general infrastructure repository."
  type        = string
}

variable "private_subnet_ids" {
  description = "IDs of private database subnets in at least two Availability Zones, created by the general infrastructure repository."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2 && length(distinct(var.private_subnet_ids)) >= 2
    error_message = "Provide at least two distinct private subnet IDs."
  }
}

variable "application_security_group_id" {
  description = "Existing EKS workload/node Security Group allowed to connect to PostgreSQL."
  type        = string
}

variable "postgres_major_version" {
  description = "PostgreSQL major version used by the DB parameter group, for example 17."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{2}$", var.postgres_major_version))
    error_message = "Set a supported PostgreSQL major version as two digits."
  }
}

variable "postgres_engine_version" {
  description = "Exact PostgreSQL engine version supported by RDS in the selected region."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+(\\.[0-9]+)?$", var.postgres_engine_version))
    error_message = "Set an exact PostgreSQL engine version such as major.minor or major.minor.patch."
  }
}

variable "instance_class" {
  description = "RDS instance class. POC defaults are not workload-sized."
  type        = string
}

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9_]{0,62}$", var.database_name))
    error_message = "The database name must start with a letter and contain at most 63 alphanumeric characters or underscores."
  }
}

variable "master_username" {
  description = "Master username; its password is generated and managed by RDS in Secrets Manager."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9_]{0,62}$", var.master_username))
    error_message = "The master username must start with a letter and contain at most 63 alphanumeric characters or underscores."
  }
}

variable "allocated_storage_gib" {
  description = "Provisioned gp3 storage in GiB."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage_gib >= 20 && var.allocated_storage_gib <= 65536
    error_message = "PostgreSQL RDS storage must be between 20 and 65536 GiB."
  }
}

variable "backup_retention_period" {
  description = "Automated backup retention in days. Set to 0 only for disposable POC instances."
  type        = number

  validation {
    condition     = var.backup_retention_period >= 0 && var.backup_retention_period <= 35
    error_message = "Backup retention must be between 0 and 35 days."
  }
}

variable "multi_az" {
  description = "Whether to deploy a standby in another Availability Zone."
  type        = bool
}

variable "deletion_protection" {
  description = "Whether RDS deletion protection is enabled."
  type        = bool
}

variable "skip_final_snapshot" {
  description = "Whether to skip the final snapshot on deletion. Enable only for disposable instances."
  type        = bool
}

variable "final_snapshot_identifier" {
  description = "Final snapshot name required when skip_final_snapshot is false."
  type        = string
  default     = null
  nullable    = true
}

variable "tags" {
  description = "Tags applied to RDS resources."
  type        = map(string)
  default     = {}
}
