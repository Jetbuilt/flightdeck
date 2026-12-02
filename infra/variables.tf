variable "ec2_public_key" {
  description = "SSH public key material for the EC2 key pair"
  type        = string
  default     = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM3fDEoUBrRypPqg8oVpG+EWkx8aaFDfvOUbsVm2RHpc"
}

variable "cloudflare_api_token" {
  description = "Cloudflare API token with Zone:DNS:Edit permissions"
  type        = string
  sensitive   = true
}
