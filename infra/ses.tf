locals {
  mail_domain = "id.jetbuilt.com"
}

resource "aws_sesv2_email_identity" "id" {
  email_identity = local.mail_domain
}

resource "cloudflare_record" "ses_dkim" {
  count   = 3
  zone_id = data.cloudflare_zone.jetbuilt.id
  name    = "${aws_sesv2_email_identity.id.dkim_signing_attributes[0].tokens[count.index]}._domainkey.id"
  type    = "CNAME"
  content = "${aws_sesv2_email_identity.id.dkim_signing_attributes[0].tokens[count.index]}.dkim.amazonses.com"
  proxied = false
}

resource "aws_iam_user" "authentik_smtp" {
  name = "authentik-smtp"
  path = "/flightdeck/"
}

resource "aws_iam_user_policy" "authentik_smtp" {
  name = "ses-send"
  user = aws_iam_user.authentik_smtp.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "ses:SendRawEmail"
      Resource = aws_sesv2_email_identity.id.arn
    }]
  })
}

resource "aws_iam_access_key" "authentik_smtp" {
  user = aws_iam_user.authentik_smtp.name
}

resource "aws_secretsmanager_secret" "authentik_smtp" {
  name        = "flightdeck/authentik/smtp"
  description = "Authentik SES SMTP credentials (compose env)"
}

resource "aws_secretsmanager_secret_version" "authentik_smtp" {
  secret_id = aws_secretsmanager_secret.authentik_smtp.id
  secret_string = jsonencode({
    SMTP_USERNAME = aws_iam_access_key.authentik_smtp.id
    SMTP_PASSWORD = aws_iam_access_key.authentik_smtp.ses_smtp_password_v4
  })
}
