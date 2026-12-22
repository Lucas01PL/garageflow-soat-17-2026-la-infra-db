provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "garageflow"
      Environment = "prod-poc"
      ManagedBy   = "Terraform"
    }
  }
}

module "postgresql" {
  source = "../../modules/postgresql-rds"

  identifier                    = "garageflow-prod-poc-postgresql"
  vpc_id                        = var.vpc_id
  private_subnet_ids            = var.private_subnet_ids
  application_security_group_id = var.application_security_group_id
  postgres_major_version        = var.postgres_major_version
  postgres_engine_version       = var.postgres_engine_version
  instance_class                = "db.t4g.small"
  database_name                 = "garageflow"
  master_username               = var.master_username
  allocated_storage_gib         = 20

  multi_az                  = false
  backup_retention_period   = 0
  deletion_protection       = false
  skip_final_snapshot       = true
  final_snapshot_identifier = null

  tags = {
    Environment = "prod-poc"
    Lifecycle   = "ephemeral"
  }
}
