# The state bucket name contains the account ID, so it is not stored in Git.
# Pass it when you run terraform init:
#   terraform init -backend-config=params/dev/backend.tfvars -backend-config="bucket=<state-bucket>"
terraform {
  backend "s3" {}
}
