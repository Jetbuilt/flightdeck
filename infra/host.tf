data "aws_caller_identity" "current" {}

locals {
  host_scripts = ["flightdeck-alert", "flightdeck-backup", "flightdeck-compose", "flightdeck-provision", "flightdeck-release-check", "flightdeck-update"]

  units = {
    "flightdeck-backup.service"        = ["[Unit]", "Description=Back up flightdeck databases to S3", "OnFailure=flightdeck-alert@%n.service", "[Service]", "Type=oneshot", "ExecStart=/usr/local/bin/flightdeck-backup ${aws_s3_bucket.backups.bucket}"]
    "flightdeck-backup.timer"          = ["[Unit]", "Description=Nightly flightdeck database backup", "[Timer]", "OnCalendar=*-*-* 09:00:00 UTC", "RandomizedDelaySec=15m", "Persistent=true", "[Install]", "WantedBy=timers.target"]
    "flightdeck-update.service"        = ["[Unit]", "Description=Pull and restart flightdeck compose projects", "OnFailure=flightdeck-alert@%n.service", "[Service]", "Type=oneshot", "ExecCondition=/bin/sh -c \"test $$(systemctl show -P Result flightdeck-backup.service) = success\"", "ExecStart=/usr/local/bin/flightdeck-update"]
    "flightdeck-alert@.service"        = ["[Unit]", "Description=Alert on %i failure", "[Service]", "Type=oneshot", "ExecStart=/usr/local/bin/flightdeck-alert ${aws_sns_topic.alerts.arn} %i"]
    "flightdeck-release-check.service" = ["[Unit]", "Description=Check for a new Authentik feature release", "OnFailure=flightdeck-alert@%n.service", "[Service]", "Type=oneshot", "ExecStart=/usr/local/bin/flightdeck-release-check ${aws_sns_topic.alerts.arn}"]
    "flightdeck-release-check.timer"   = ["[Unit]", "Description=Weekly Authentik release check", "[Timer]", "OnCalendar=Mon *-*-* 15:00:00 UTC", "Persistent=true", "[Install]", "WantedBy=timers.target"]
    "flightdeck-update.timer"          = ["[Unit]", "Description=Nightly flightdeck image updates", "[Timer]", "OnCalendar=*-*-* 10:00:00 UTC", "Persistent=true", "[Install]", "WantedBy=timers.target"]
  }

  host_install = join("\n", concat(
    ["snap list aws-cli >/dev/null 2>&1 || snap install aws-cli --classic"],
    flatten([for name in local.host_scripts : [
      "base64 -d > /usr/local/bin/${name} <<'B64'",
      filebase64("${path.module}/../host/${name}"),
      "B64",
      "chmod 755 /usr/local/bin/${name}",
    ]]),
    [for name, lines in local.units : "printf '%s\\n' ${join(" ", [for l in lines : "'${l}'"])} > /etc/systemd/system/${name}"],
    [
      "/usr/local/bin/flightdeck-provision ${aws_ebs_volume.flightdeck_data.id}",
      "install -d -o ubuntu -g ubuntu /opt/flightdeck",
      "systemctl daemon-reload",
      "systemctl enable --now flightdeck-backup.timer flightdeck-update.timer flightdeck-release-check.timer",
    ],
  ))
}

resource "aws_iam_role_policy" "compose_secrets" {
  name = "compose-secrets"
  role = aws_iam_role.flightdeck.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "secretsmanager:GetSecretValue"
        Resource = "arn:aws:secretsmanager:us-east-1:${data.aws_caller_identity.current.account_id}:secret:flightdeck/*"
      },
      {
        Effect   = "Allow"
        Action   = "secretsmanager:ListSecrets"
        Resource = "*"
      }
    ]
  })
}

moved {
  from = aws_ssm_association.backup_install
  to   = aws_ssm_association.host_install
}

resource "aws_ssm_association" "host_install" {
  name             = "AWS-RunShellScript"
  association_name = "flightdeck-host-install"

  targets {
    key    = "InstanceIds"
    values = [aws_instance.flightdeck.id]
  }

  depends_on = [aws_volume_attachment.flightdeck_data]

  parameters = {
    commands = local.host_install
  }
}
