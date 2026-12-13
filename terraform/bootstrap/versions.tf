terraform {
  required_version = "~> 1.14"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }

  # No backend block: this stack creates the state bucket, so its own
  # state stays in a local file.
}
