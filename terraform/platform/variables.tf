# No defaults on purpose: every value comes from params/<env>/terraform.tfvars,
# so one file shows the complete settings of an environment.

variable "region" {
  description = "AWS region for every resource in this stack."
  type        = string
}

variable "name" {
  description = "Name prefix for every resource, e.g. \"jenkins-cicd\"."
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR block (/16). The subnets are carved out of it."
  type        = string
}

variable "single_nat_gateway" {
  description = "true = one shared NAT gateway (cheaper, single point of failure). false = one NAT gateway per AZ."
  type        = bool
}

variable "kms_keys" {
  description = "KMS keys to create. Must include \"shared\" (flow logs, images). Add one name per environment when its secrets need their own key."
  type        = list(string)

  validation {
    condition     = contains(var.kms_keys, "shared")
    error_message = "kms_keys must include \"shared\"."
  }
}

variable "ecr_repositories" {
  description = "Image repositories to create. Add a name to add a repository."
  type        = list(string)
}

variable "ecr_force_delete" {
  description = "true lets terraform destroy delete repositories that still hold images (fine for dev, not for prod)."
  type        = bool
}
