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
