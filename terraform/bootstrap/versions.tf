terraform {
  required_version = "~> 1.14"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }

  # No backend block on purpose: this stack creates the bucket that every other
  # stack stores its state in, so its own state stays in a local file.
}
