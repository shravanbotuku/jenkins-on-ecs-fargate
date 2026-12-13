terraform {
  # Root stacks pin the Terraform minor line they are tested with; CI uses the same version.
  # 1.10+ is also the floor for S3 native state locking (use_lockfile in params/*/backend.tfvars).
  required_version = "~> 1.14"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }
}
