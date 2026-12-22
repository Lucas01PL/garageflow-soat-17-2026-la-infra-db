data "aws_subnet" "database" {
  for_each = toset(var.private_subnet_ids)
  id       = each.value
}

data "aws_route_table" "database" {
  for_each  = toset(var.private_subnet_ids)
  subnet_id = each.value
}

data "aws_security_group" "application" {
  id = var.application_security_group_id
}

resource "aws_db_subnet_group" "this" {
  name        = "${var.identifier}-subnets"
  description = "Private subnets for ${var.identifier}"
  subnet_ids  = var.private_subnet_ids

  tags = merge(var.tags, {
    Name = "${var.identifier}-subnets"
  })

  lifecycle {
    precondition {
      condition = alltrue([
        for subnet in data.aws_subnet.database : subnet.vpc_id == var.vpc_id
      ])
      error_message = "Every database subnet must belong to the VPC provided by the general infrastructure."
    }

    precondition {
      condition = length(distinct([
        for subnet in data.aws_subnet.database : subnet.availability_zone_id
      ])) >= 2
      error_message = "The RDS DB subnet group requires subnets in at least two Availability Zones."
    }

    precondition {
      condition = alltrue(flatten([
        for route_table in data.aws_route_table.database : [
          for route in route_table.routes : !try(startswith(route.gateway_id, "igw-"), false)
        ]
      ]))
      error_message = "Database subnets must not have a direct route to an Internet Gateway; provide private subnets."
    }
  }
}

resource "aws_security_group" "this" {
  name        = "${var.identifier}-sg"
  description = "PostgreSQL access from the application Security Group only"
  vpc_id      = var.vpc_id
  egress      = []

  tags = merge(var.tags, {
    Name = "${var.identifier}-sg"
  })

  lifecycle {
    precondition {
      condition     = data.aws_security_group.application.vpc_id == var.vpc_id
      error_message = "The application Security Group must belong to the same VPC as the RDS instance."
    }
  }
}

resource "aws_vpc_security_group_ingress_rule" "postgresql_from_application" {
  security_group_id            = aws_security_group.this.id
  referenced_security_group_id = var.application_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  description                  = "PostgreSQL from EKS application workloads"
}

resource "aws_db_parameter_group" "this" {
  name        = "${var.identifier}-postgres${var.postgres_major_version}"
  family      = "postgres${var.postgres_major_version}"
  description = "PostgreSQL TLS enforcement for ${var.identifier}"

  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "immediate"
  }

  tags = merge(var.tags, {
    Name = "${var.identifier}-postgres${var.postgres_major_version}"
  })
}

resource "aws_db_instance" "this" {
  identifier     = var.identifier
  engine         = "postgres"
  engine_version = var.postgres_engine_version
  instance_class = var.instance_class

  db_name  = var.database_name
  username = var.master_username
  port     = 5432

  manage_master_user_password = true

  allocated_storage     = var.allocated_storage_gib
  max_allocated_storage = 0
  storage_type          = "gp3"
  storage_encrypted     = true

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]
  parameter_group_name   = aws_db_parameter_group.this.name
  publicly_accessible    = false

  multi_az                    = var.multi_az
  backup_retention_period     = var.backup_retention_period
  delete_automated_backups    = true
  deletion_protection         = var.deletion_protection
  skip_final_snapshot         = var.skip_final_snapshot
  final_snapshot_identifier   = var.final_snapshot_identifier
  auto_minor_version_upgrade  = true
  allow_major_version_upgrade = false
  apply_immediately           = true

  performance_insights_enabled = false
  monitoring_interval          = 0

  tags = merge(var.tags, {
    Name = var.identifier
  })

  lifecycle {
    precondition {
      condition     = startswith(var.postgres_engine_version, "${var.postgres_major_version}.")
      error_message = "The exact PostgreSQL engine version must match postgres_major_version."
    }

    precondition {
      condition     = var.skip_final_snapshot || (var.final_snapshot_identifier != null && var.final_snapshot_identifier != "")
      error_message = "Set a final_snapshot_identifier unless skip_final_snapshot is true."
    }
  }
}
