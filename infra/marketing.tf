data "aws_vpc" "staging" {
  tags = {
    Name = "jetbuilt-staging"
  }
}

resource "aws_security_group" "marketing" {
  name        = "marketing-web"
  description = "Marketing host: HTTP/HTTPS from Cloudflare only"
  vpc_id      = data.aws_vpc.staging.id

  dynamic "ingress" {
    for_each = [80, 443]
    content {
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = data.cloudflare_ip_ranges.cloudflare.ipv4_cidr_blocks
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "marketing-web" }
}

resource "aws_iam_role" "marketing" {
  name = "marketing"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "marketing_ssm" {
  role       = aws_iam_role.marketing.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "marketing_uploads" {
  name = "jetbuilt-marketing-bucket"
  role = aws_iam_role.marketing.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:AbortMultipartUpload",
          "s3:DeleteObject",
          "s3:GetObject",
          "s3:GetObjectAcl",
          "s3:ListMultipartUploadParts",
          "s3:PutObject",
          "s3:PutObjectAcl",
        ]
        Resource = "arn:aws:s3:::jetbuilt-marketing/*"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket"]
        Resource = "arn:aws:s3:::jetbuilt-marketing"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "marketing" {
  name = "marketing"
  role = aws_iam_role.marketing.name
}

import {
  to = aws_vpc_security_group_ingress_rule.marketing_db
  id = "sgr-0a059e2de603ae4b3"
}

resource "aws_vpc_security_group_ingress_rule" "marketing_db" {
  security_group_id            = "sg-0f39896921dded259"
  referenced_security_group_id = aws_security_group.marketing.id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
  description                  = "WordPress on marketing host"
}

locals {
  cloudflare_account_id    = data.cloudflare_zone.jetbuilt.account_id
  cloudflare_github_idp_id = "a782ca20-9f86-4b94-81ad-4124cf5520b1"
  wordpress_hosts          = ["jetbuilt.com", "www.jetbuilt.com"]
}

resource "cloudflare_zero_trust_access_policy" "wordpress_staff" {
  account_id = local.cloudflare_account_id
  name       = "WordPress admin staff"
  decision   = "allow"

  include {
    github {
      identity_provider_id = local.cloudflare_github_idp_id
      name                 = "Jetbuilt"
      teams                = ["Staff"]
    }
  }
}

resource "cloudflare_zero_trust_access_policy" "wordpress_public" {
  account_id = local.cloudflare_account_id
  name       = "WordPress front-end endpoints"
  decision   = "bypass"

  include {
    everyone = true
  }
}

resource "cloudflare_zero_trust_access_application" "wordpress_admin" {
  account_id                = local.cloudflare_account_id
  name                      = "WordPress admin"
  domain                    = "jetbuilt.com/wp/wp-admin"
  type                      = "self_hosted"
  session_duration          = "24h"
  allowed_idps              = [local.cloudflare_github_idp_id]
  auto_redirect_to_identity = true
  policies                  = [cloudflare_zero_trust_access_policy.wordpress_staff.id]

  dynamic "destinations" {
    for_each = setproduct(local.wordpress_hosts, ["wp/wp-admin", "wp/wp-login.php"])
    content {
      uri = "${destinations.value[0]}/${destinations.value[1]}"
    }
  }
}

resource "cloudflare_zero_trust_access_application" "wordpress_public" {
  account_id = local.cloudflare_account_id
  name       = "WordPress front-end endpoints"
  domain     = "jetbuilt.com/wp/wp-admin/admin-ajax.php"
  type       = "self_hosted"
  policies   = [cloudflare_zero_trust_access_policy.wordpress_public.id]

  dynamic "destinations" {
    for_each = setproduct(local.wordpress_hosts, ["wp/wp-admin/admin-ajax.php", "wp/wp-admin/admin-post.php"])
    content {
      uri = "${destinations.value[0]}/${destinations.value[1]}"
    }
  }
}

resource "cloudflare_zero_trust_access_policy" "authentik_staff" {
  account_id = local.cloudflare_account_id
  name       = "Authentik staff"
  decision   = "allow"

  include {
    saml {
      identity_provider_id = cloudflare_zero_trust_access_identity_provider.authentik.id
      attribute_name       = "http://schemas.xmlsoap.org/claims/Group"
      attribute_value      = "Staff"
    }
  }
}

resource "cloudflare_zero_trust_access_application" "wordpress_staging" {
  account_id                = local.cloudflare_account_id
  name                      = "WordPress staging"
  domain                    = "wp-staging.jetbuilt.com"
  type                      = "self_hosted"
  session_duration          = "24h"
  allowed_idps              = [cloudflare_zero_trust_access_identity_provider.authentik.id]
  auto_redirect_to_identity = true
  policies                  = [cloudflare_zero_trust_access_policy.authentik_staff.id]
}
