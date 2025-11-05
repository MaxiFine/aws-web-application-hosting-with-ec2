/*
Terraform configuration for provisioning an Amazon RDS instance with enhanced security and monitoring.
Includes:
- RDS engine version selection and parameter group customization
- Private subnet group for database placement
- IAM role for Enhanced Monitoring with CloudWatch
- Encrypted RDS instance (PostgreSQL/MySQL) with automatic password management via Secrets Manager
- IAM policy for controlled application access to database secrets
*/

data "aws_rds_engine_version" "selected" {
  engine             = var.db_settings.engine
  version            = var.db_settings.engine_version
  include_all        = true
  default_only       = false
}

## RDS Subnet Group
resource "aws_db_subnet_group" "rds_subnets" {
  name       = "rds-subnets"
  subnet_ids = var.db_subnet_ids

  tags = merge(var.tags, {
    Name         = "RDS Subnets Group Private Subs"
    ResourceName = "RDS-Subnets-Group-Private-Subs"
  })
}


## IAM Role for RDS Enhanced Monitoring
resource "aws_iam_role" "rds_monitoring_role" {
  name = "rds-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Action = "sts:AssumeRole",
        Effect = "Allow",
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      }
    ]
  })
}

## Attach the AmazonRDSEnhancedMonitoringRole policy to the role
resource "aws_iam_role_policy_attachment" "rds_monitoring_attachment" {
  role       = aws_iam_role.rds_monitoring_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

## RDS's Parameter Group
resource "aws_db_parameter_group" "rds_db_pmg" {
  name   = "ps-gd-pg"
  family = data.aws_rds_engine_version.selected.parameter_group_family

  parameter {
    name         = "max_connections"
    value        = "100"
    apply_method = "pending-reboot"
  }

  parameter {
    name         = "statement_timeout"
    value        = "15000"
    apply_method = "immediate"
  }

  parameter {
    name         = "work_mem"
    value        = "4096"
    apply_method = "pending-reboot"
  }
}

# RDS Instance
resource "aws_db_instance" "web_scenario_db" {
  allocated_storage = var.db_settings.allocated_storage
  storage_type      = var.db_settings.storage_type
  engine            = var.db_settings.engine
  engine_version    = var.db_settings.engine_version
  instance_class    = var.db_settings.instance_class
  identifier        = var.db_settings.identifier_name

  # Specify the master username (required even with Secrets Manager)
  db_name  = var.db_settings.name
  username = var.db_settings.username

  # Using AWS Secrets Manager for password management
  manage_master_user_password = true

  vpc_security_group_ids = [var.db_sg_id]
  db_subnet_group_name   = aws_db_subnet_group.rds_subnets.name

  backup_retention_period = 7
  backup_window           = "03:00-04:00"
  maintenance_window      = "mon:04:00-mon:04:30"

  skip_final_snapshot       = true
  final_snapshot_identifier = "db-snap"

  monitoring_interval          = 60
  monitoring_role_arn          = aws_iam_role.rds_monitoring_role.arn
  performance_insights_enabled = true

  storage_encrypted    = true
  parameter_group_name = aws_db_parameter_group.rds_db_pmg.name
  multi_az             = var.db_settings.multi_az_deployment
  tags = merge(var.tags, {
    Name         = "Postgres-RDS-Instance"
    ResourceName = "Postgres-RDS-Instance"
    Type         = "Main DB Instance"
  })
}

# IAM policy for applications to access the database secrets
resource "aws_iam_policy" "rds_secrets_access" {
  name        = "rds-secrets-access-policy"
  description = "Policy to allow applications to access RDS secrets"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = aws_db_instance.web_scenario_db.master_user_secret[0].secret_arn
      }

    ]
  })
}

