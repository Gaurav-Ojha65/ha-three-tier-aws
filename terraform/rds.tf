# rds.tf
# --------------------------------------------------------------------
# WHAT: A DB subnet group (spanning the private subnets) and the Amazon
#       RDS MySQL instance.
# WHY : RDS is a managed database — AWS handles patching, backups, etc.
#       Placing it in the private subnets keeps it unreachable from the
#       internet; only the web tier's security group can connect.
# --------------------------------------------------------------------

# RDS requires a "subnet group" listing the subnets it may live in.
# It must span at least two AZs — that is why we pass all private subnets.
resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-db-subnet-group"
  subnet_ids = aws_subnet.private[*].id

  tags = { Name = "${var.project_name}-db-subnet-group" }
}

# The managed MySQL database instance.
resource "aws_db_instance" "mysql" {
  identifier     = "${var.project_name}-mysql"
  engine         = "mysql"
  engine_version = var.db_engine_version
  instance_class = var.db_instance_class

  allocated_storage = var.db_allocated_storage
  storage_type      = "gp3" # modern general-purpose SSD.

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password # supplied via terraform.tfvars (marked sensitive).

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  multi_az               = var.db_multi_az # standby in a 2nd AZ if true.

  publicly_accessible = false # NEVER expose the database to the internet.

  # --- Settings chosen to make a LEARNING project easy to tear down ---
  skip_final_snapshot     = true  # do not force a final backup on destroy.
  deletion_protection     = false # allow `terraform destroy` to remove it.
  backup_retention_period = 0     # 0 = disable automated backups (cheaper for a demo).
  # For PRODUCTION you would flip these: skip_final_snapshot=false,
  # deletion_protection=true, and a non-zero backup_retention_period.

  tags = { Name = "${var.project_name}-mysql" }
}
