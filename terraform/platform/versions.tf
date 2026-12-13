terraform {
  # The Terraform version this stack is tested with. CI uses the same one.
  required_version = "~> 1.14"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }
}
