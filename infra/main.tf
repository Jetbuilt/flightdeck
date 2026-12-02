data "aws_vpc" "main" {
  tags = {
    Name = "jetbuilt"
  }
}

data "aws_subnets" "main_1a" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.main.id]
  }
  filter {
    name   = "availabilityZone"
    values = ["us-east-1a"]
  }
}

data "cloudflare_ip_ranges" "cloudflare" {}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-resolute-26.04-arm64-server-*"]
  }
}

resource "aws_key_pair" "flightdeck" {
  key_name   = "flightdeck"
  public_key = var.ec2_public_key
}

resource "aws_security_group" "flightdeck" {
  name        = "flightdeck"
  description = "Flightdeck: HTTP/HTTPS from Cloudflare only"
  vpc_id      = data.aws_vpc.main.id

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

  tags = { Name = "flightdeck" }
}

resource "aws_iam_role" "flightdeck" {
  name = "flightdeck"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.flightdeck.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "jetbot_staging" {
  name = "jetbot-staging"
  role = aws_iam_role.flightdeck.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ec2:DescribeInstances", "ec2:DescribeTags"]
        Resource = "*"
      },
      {
        Effect    = "Allow"
        Action    = "ec2:StopInstances"
        Resource  = "*"
        Condition = { StringEquals = { "ec2:ResourceTag/staging" = "true" } }
      }
    ]
  })
}

resource "aws_iam_instance_profile" "flightdeck" {
  name = "flightdeck"
  role = aws_iam_role.flightdeck.name
}

resource "aws_instance" "flightdeck_arm" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t4g.large"
  key_name               = aws_key_pair.flightdeck.key_name
  subnet_id              = data.aws_subnets.main_1a.ids[0]
  vpc_security_group_ids = [aws_security_group.flightdeck.id]
  iam_instance_profile   = aws_iam_instance_profile.flightdeck.name

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl set-hostname flightdeck
    fallocate -l 4G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
    echo 'vm.swappiness=10' > /etc/sysctl.d/99-swappiness.conf
    sysctl -p /etc/sysctl.d/99-swappiness.conf
  EOF

  metadata_options {
    http_endpoint               = "enabled"
    http_put_response_hop_limit = 2
    http_tokens                 = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 40
  }

  lifecycle {
    ignore_changes = [ami, user_data]
  }

  tags = { Name = "flightdeck" }
}

resource "aws_eip" "flightdeck" {
  domain   = "vpc"
  instance = aws_instance.flightdeck_arm.id

  tags = { Name = "flightdeck" }
}

resource "aws_iam_role_policy" "deny_parameter_store" {
  for_each = toset([aws_iam_role.flightdeck.name, aws_iam_role.marketing.name])
  name     = "deny-parameter-store"
  role     = each.value

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Deny"
      Action   = ["ssm:GetParameter", "ssm:GetParameters", "ssm:GetParametersByPath", "ssm:GetParameterHistory"]
      Resource = "*"
    }]
  })
}

data "aws_ami" "ubuntu_amd64" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-resolute-26.04-amd64-server-*"]
  }
}

resource "aws_instance" "flightdeck" {
  ami                     = data.aws_ami.ubuntu_amd64.id
  instance_type           = "t3a.large"
  key_name                = aws_key_pair.flightdeck.key_name
  subnet_id               = data.aws_subnets.main_1a.ids[0]
  vpc_security_group_ids  = [aws_security_group.flightdeck.id]
  iam_instance_profile    = aws_iam_instance_profile.flightdeck.name
  disable_api_termination = true

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl set-hostname flightdeck
    fallocate -l 4G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo '/swapfile none swap sw 0 0' >> /etc/fstab
    echo 'vm.swappiness=10' > /etc/sysctl.d/99-swappiness.conf
    sysctl -p /etc/sysctl.d/99-swappiness.conf
  EOF

  metadata_options {
    http_endpoint               = "enabled"
    http_put_response_hop_limit = 2
    http_tokens                 = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 30
    encrypted   = true
  }

  lifecycle {
    ignore_changes = [ami, user_data]
  }

  tags = { Name = "flightdeck" }
}

resource "aws_ebs_volume" "flightdeck_data" {
  availability_zone = aws_instance.flightdeck.availability_zone
  size              = 40
  type              = "gp3"
  encrypted         = true

  tags = { Name = "flightdeck-data" }
}

resource "aws_volume_attachment" "flightdeck_data" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.flightdeck_data.id
  instance_id = aws_instance.flightdeck.id
}
