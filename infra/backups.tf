resource "aws_s3_bucket" "backups" {
  bucket = "jetbuilt-flightdeck-backups"
}

resource "aws_s3_bucket_public_access_block" "backups" {
  bucket                  = aws_s3_bucket.backups.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    id     = "expire"
    status = "Enabled"
    filter {}

    expiration {
      days = 30
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }
}

resource "aws_iam_role_policy" "backups" {
  name = "backups-write"
  role = aws_iam_role.flightdeck.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:PutObject", "s3:AbortMultipartUpload"]
      Resource = "${aws_s3_bucket.backups.arn}/*"
    }]
  })
}

locals {
  backup_install = join("\n", [
    "snap list aws-cli >/dev/null 2>&1 || snap install aws-cli --classic",
    "base64 -d > /usr/local/bin/flightdeck-backup <<'B64'",
    filebase64("${path.module}/../backup/flightdeck-backup"),
    "B64",
    "chmod 755 /usr/local/bin/flightdeck-backup",
    "printf '%s\\n' '[Unit]' 'Description=Back up flightdeck databases to S3' '[Service]' 'Type=oneshot' 'ExecStart=/usr/local/bin/flightdeck-backup ${aws_s3_bucket.backups.bucket}' > /etc/systemd/system/flightdeck-backup.service",
    "printf '%s\\n' '[Unit]' 'Description=Nightly flightdeck database backup' '[Timer]' 'OnCalendar=*-*-* 09:00:00 UTC' 'RandomizedDelaySec=15m' 'Persistent=true' '[Install]' 'WantedBy=timers.target' > /etc/systemd/system/flightdeck-backup.timer",
    "systemctl daemon-reload",
    "systemctl enable --now flightdeck-backup.timer",
  ])
}

resource "aws_ssm_association" "backup_install" {
  name             = "AWS-RunShellScript"
  association_name = "flightdeck-backup-install"

  targets {
    key    = "InstanceIds"
    values = [aws_instance.flightdeck.id]
  }

  parameters = {
    commands = local.backup_install
  }
}
