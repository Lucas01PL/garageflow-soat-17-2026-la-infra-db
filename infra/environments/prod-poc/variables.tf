variable "aws_region" {
  description = "AWS region where the general infrastructure and database are deployed."
  type        = string
  default     = "us-east-1"
}

variable "vpc_id" {
  description = "Existing VPC ID provided by the general infrastructure deployment."
  type        = string
}

variable "private_subnet_ids" {
  description = "At least two private database subnet IDs in distinct Availability Zones."
  type        = list(string)
}

variable "application_security_group_id" {
  description = "Existing EKS application/node Security Group ID provided by the general infrastructure deployment."
  type        = string
}

variable "postgres_major_version" {
  description = "PostgreSQL major version supported by RDS in the selected region."
  type        = string
}

variable "postgres_engine_version" {
  description = "Exact PostgreSQL engine version supported by RDS in the selected region."
  type        = string
}

variable "master_username" {
  description = "RDS master username; password is generated and managed by RDS."
  type        = string
  default     = "garageflow_admin"
}
