terraform {
  backend "s3" {
    bucket = "jetbuilt-infra-state"
    key    = "flightdeck/terraform.tfstate"
    region = "us-east-1"
  }
}
