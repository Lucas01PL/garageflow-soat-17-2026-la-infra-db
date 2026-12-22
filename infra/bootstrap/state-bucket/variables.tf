variable "aws_region" {
  description = "AWS region where the Terraform state bucket is created."
  type        = string
  default     = "us-east-1"
}

variable "state_bucket_name" {
  description = "Globally unique S3 bucket name reserved for Terraform states."
  type        = string

  validation {
    condition     = length(var.state_bucket_name) >= 3 && length(var.state_bucket_name) <= 63 && can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.state_bucket_name))
    error_message = "Use a globally unique S3-compatible name containing lowercase letters, numbers, and hyphens."
  }

  validation {
    condition     = !can(regex("--", var.state_bucket_name))
    error_message = "The state bucket name cannot contain consecutive hyphens."
  }

  validation {
    condition     = !can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+$", var.state_bucket_name))
    error_message = "The state bucket name cannot be formatted as an IPv4 address."
  }
}

variable "tags" {
  description = "Tags applied to the state bucket."
  type        = map(string)
  default     = {}
}
