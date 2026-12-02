data "aws_subnets" "main" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.main.id]
  }
}

ephemeral "aws_secretsmanager_secret_version" "authentik" {
  secret_id = "flightdeck/authentik"
}

resource "aws_db_subnet_group" "authentik" {
  name       = "authentik"
  subnet_ids = data.aws_subnets.main.ids
}

resource "aws_security_group" "authentik_db" {
  name        = "authentik-db"
  description = "Authentik Postgres: from flightdeck only"
  vpc_id      = data.aws_vpc.main.id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.flightdeck.id]
  }

  tags = { Name = "authentik-db" }
}

resource "aws_db_instance" "authentik" {
  identifier     = "authentik"
  engine         = "postgres"
  engine_version = "17"
  instance_class = "db.t4g.micro"

  allocated_storage     = 20
  max_allocated_storage = 100
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name             = "authentik"
  username            = "authentik"
  password_wo         = jsondecode(ephemeral.aws_secretsmanager_secret_version.authentik.secret_string)["PG_PASS"]
  password_wo_version = 1

  db_subnet_group_name   = aws_db_subnet_group.authentik.name
  vpc_security_group_ids = [aws_security_group.authentik_db.id]
  publicly_accessible    = false

  auto_minor_version_upgrade = true
  backup_retention_period    = 14
  copy_tags_to_snapshot      = true
  deletion_protection        = true
  skip_final_snapshot        = false
  final_snapshot_identifier  = "authentik-final"
}

output "authentik_db_endpoint" {
  value = aws_db_instance.authentik.address
}
