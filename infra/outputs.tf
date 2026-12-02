output "instance_id" {
  value = aws_instance.flightdeck_arm.id
}

output "elastic_ip" {
  value = aws_eip.flightdeck.public_ip
}

output "private_ip" {
  value = aws_instance.flightdeck_arm.private_ip
}

output "role_arn" {
  value = aws_iam_role.flightdeck.arn
}

output "marketing_security_group_id" {
  value = aws_security_group.marketing.id
}
