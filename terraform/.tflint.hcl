# tflint settings for all Terraform code. Run from this folder:
#   tflint --init
#   tflint --recursive --config "$PWD/.tflint.hcl"
config {
  call_module_type = "local"
}

plugin "terraform" {
  enabled = true
  preset  = "all"
}

plugin "aws" {
  enabled = true
  version = "0.50.0"
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}

# The bootstrap stack names its files by topic (state_bucket.tf, github_oidc.tf)
# instead of main.tf. That is easier to read than one big file.
rule "terraform_standard_module_structure" {
  enabled = false
}
