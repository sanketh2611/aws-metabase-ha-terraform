resource "aws_db_subnet_group" "main" {
  name       = "${var.name}-db-subnets"
  subnet_ids = var.subnet_ids
}

resource "aws_db_instance" "main" {
  identifier = "${var.name}-postgres"

  copy_tags_to_snapshot = true

  performance_insights_enabled          = true
  performance_insights_retention_period = 7

  enabled_cloudwatch_logs_exports = ["postgresql", "upgrade"]

  depends_on = [aws_cloudwatch_log_group.rds]

  engine         = "postgres"
  engine_version = "16"
  instance_class = var.instance_class

  allocated_storage     = 20
  max_allocated_storage = 50
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = "metabaseappdb"
  username = "metabaseadmin"

  manage_master_user_password = true

  port                   = 5432
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.security_group_id]

  publicly_accessible = false
  multi_az            = var.multi_az

  backup_retention_period = var.multi_az ? 7 : 1

  auto_minor_version_upgrade = true

  deletion_protection       = var.multi_az && !var.disposable_lab
  skip_final_snapshot       = !var.multi_az || var.disposable_lab
  final_snapshot_identifier = var.multi_az && !var.disposable_lab ? "${var.name}-final" : null

  tags = {
    Name = "${var.name}-postgres"
  }
}

resource "aws_cloudwatch_log_group" "rds" {
  for_each = toset(["postgresql", "upgrade"])

  name              = "/aws/rds/instance/${var.name}-postgres/${each.key}"
  retention_in_days = 7
}