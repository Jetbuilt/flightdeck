locals {
  mail_domain = "id.jetbuilt.com"
}

resource "aws_sesv2_email_identity" "id" {
  email_identity = local.mail_domain
}

resource "aws_sesv2_email_identity" "recipients" {
  email_identity = "jetbuilt.com"
}

locals {
  ses_dkim = merge(
    { for i in range(3) : "id-${i}" => { token = aws_sesv2_email_identity.id.dkim_signing_attributes[0].tokens[i], suffix = ".id" } },
    { for i in range(3) : "root-${i}" => { token = aws_sesv2_email_identity.recipients.dkim_signing_attributes[0].tokens[i], suffix = "" } },
  )
}

resource "cloudflare_record" "ses_dkim" {
  for_each = local.ses_dkim
  zone_id  = data.cloudflare_zone.jetbuilt.id
  name     = "${each.value.token}._domainkey${each.value.suffix}"
  type     = "CNAME"
  content  = "${each.value.token}.dkim.amazonses.com"
  proxied  = false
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
      Resource = [aws_sesv2_email_identity.id.arn, aws_sesv2_email_identity.recipients.arn]
      Condition = {
        StringEquals              = { "ses:FromAddress" = "no-reply@${local.mail_domain}" }
        "ForAllValues:StringLike" = { "ses:Recipients" = ["*@jetbuilt.com"] }
      }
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
