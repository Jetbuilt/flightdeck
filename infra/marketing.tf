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
