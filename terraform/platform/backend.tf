# Partial backend: the bucket name is not stored in Git (it contains the account ID).
# Pass it when initialising, together with the environment's backend file:
#   terraform init -backend-config=params/dev/backend.tfvars -backend-config="bucket=<state-bucket>"
terraform {
  backend "s3" {}
}
