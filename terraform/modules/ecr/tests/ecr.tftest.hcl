# Plans against a mocked AWS provider; no account or credentials needed:
#   terraform init -backend=false && terraform test

mock_provider "aws" {}

variables {
  name_prefix  = "test"
  repositories = ["jenkins-controller", "jenkins-agent"]
  kms_key_arn  = "arn:aws:kms:us-east-1:111111111111:key/00000000-0000-0000-0000-000000000000"
}

run "one_repository_per_name" {
  command = plan

  assert {
    condition     = toset([for r in aws_ecr_repository.this : r.name]) == toset(["test/jenkins-controller", "test/jenkins-agent"])
    error_message = "Each name should become one repository under the prefix."
  }

  assert {
    condition     = length(aws_ecr_lifecycle_policy.this) == 2
    error_message = "Every repository needs a lifecycle policy."
  }
}

run "every_repository_is_locked_down" {
  command = plan

  assert {
    condition = alltrue([
      for r in aws_ecr_repository.this :
      r.image_tag_mutability == "IMMUTABLE"
      && r.image_scanning_configuration[0].scan_on_push
      && r.encryption_configuration[0].encryption_type == "KMS"
      && r.force_delete == false
    ])
    error_message = "Repositories must be immutable, scanned on push, KMS-encrypted, and not force-deleted by default."
  }
}
