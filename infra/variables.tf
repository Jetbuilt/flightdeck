variable "ec2_public_key" {
  description = "SSH public key material for the EC2 key pair"
  type        = string
  default     = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQC45q8VHuHecOLui3uHILhpUGllPXt9Wz6o4So37LaPURP51ltPDtBCTStNx7qcnW03hFVVd3frNcAHOvoosxzHFV6UMxLa7z1uTY6mV6gBV6OKwuG+qaKVXrtaYpqpDk2bUdbBZwYj/h3R9H7YY+aeqE+hIqoPzsv/ft2Exb6EDafxlbDP+Z5gqYzDUd5Qr/vKCqrCDG47/YIKMSSCyiiHGJxv3M8OfeXU1ltIxrcHsADNJQKxF5JBs6DL6A2dE419S8KO62v5UVQKj/9ve4OtBpl7KZLqmt0J+9Ke7mTrFe0bU/t5odqDiLgEC6vK98qLqq8WrV3X8jOXOBZhDettISnZuUNAbYVZguzglkOLRTMRyrYAfLc7dB7J5iYWGqbVKaP/uM7O1TTLap/nbSBIVziltpZK8iXlEsvRw5dzF4NESPU/Mgo+T3VoRuVBTJPyQTEv4VsF2KjXgoeV/JPLG5T4hDbjtiQa1r63BYkIQ/Eh25gOmKPYqCG051D5Y5s="
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token with Zone:DNS:Edit permissions"
  type        = string
  sensitive   = true
}
