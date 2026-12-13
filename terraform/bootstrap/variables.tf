# No defaults on purpose: every value comes from params/<env>/terraform.tfvars.

variable "region" {
  description = "AWS region for the state bucket."
  type        = string
}

variable "name" {
  description = "Name prefix for the bucket, e.g. \"jenkins-cicd\" gives \"jenkins-cicd-tfstate-<account-id>\"."
  type        = string
}

variable "noncurrent_version_days" {
  description = "Days to keep old versions of a state file before they are deleted. Versions let you roll back a bad state write."
  type        = number
}

variable "github_repository" {
  description = "Repository allowed to assume the CI roles, exactly as GitHub writes it in the OIDC token subject: \"owner@owner-id/name@repo-id\". The IDs stop a renamed or re-created repository with the same name from matching."
  type        = string
}

variable "github_environment" {
  description = "GitHub Environment whose jobs may assume the apply role. Give that environment a required reviewer."
  type        = string
}

variable "create_github_oidc_provider" {
  description = "true creates the account's GitHub OIDC provider. false reuses the existing one (an account can have only one per URL)."
  type        = bool
}
