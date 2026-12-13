# No defaults: every value comes from params/<env>/terraform.tfvars.

variable "region" {
  description = "AWS region for the state bucket."
  type        = string
}

variable "name" {
  description = "Name prefix, e.g. \"jenkins-cicd\"."
  type        = string
}

variable "noncurrent_version_days" {
  description = "Days to keep old versions of the state file."
  type        = number
}

variable "github_repository" {
  description = "Repository that may use the CI roles, written as GitHub writes it in the token: \"owner@owner-id/name@repo-id\"."
  type        = string
}

variable "github_environment" {
  description = "GitHub environment that may use the apply role. Give it a required reviewer."
  type        = string
}

variable "create_github_oidc_provider" {
  description = "true: create the GitHub provider. false: use the one that already exists (an account can have only one)."
  type        = bool
}
