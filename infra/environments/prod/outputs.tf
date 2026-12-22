output "database_endpoint" {
  description = "Private PostgreSQL endpoint."
  value       = module.postgresql.endpoint
}

output "database_port" {
  description = "PostgreSQL listener port."
  value       = module.postgresql.port
}

output "database_name" {
  description = "Initial database name."
  value       = module.postgresql.database_name
}

output "master_user_secret_arn" {
  description = "RDS-managed Secrets Manager secret ARN. No password is output."
  value       = module.postgresql.master_user_secret_arn
}

output "database_security_group_id" {
  description = "Security Group created for the PostgreSQL instance."
  value       = module.postgresql.security_group_id
}
