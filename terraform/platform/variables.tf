# No defaults: every value comes from params/<env>/terraform.tfvars,
# so one file shows all the settings of an environment.

variable "region" {
  description = "AWS region for every resource in this stack."
  type        = string
}

variable "name" {
  description = "Name prefix for every resource, e.g. \"jenkins-cicd\"."
  type        = string
}

variable "vpc_cidr" {
  description = "IP range of the VPC. Must be a /16."
  type        = string
}

variable "single_nat_gateway" {
  description = "true: one NAT gateway (cheaper). false: one per zone."
  type        = bool
}

variable "kms_keys" {
  description = "KMS keys to create. Must include \"shared\". Add a name, such as \"qa\", for each environment that needs its own key."
  type        = list(string)

  validation {
    condition     = contains(var.kms_keys, "shared")
    error_message = "kms_keys must include \"shared\"."
  }
}

variable "ecr_repositories" {
  description = "Image repositories to create."
  type        = list(string)
}

variable "ecr_force_delete" {
  description = "true: destroy also deletes repositories that still hold images. Fine for dev, not for prod."
  type        = bool
}

variable "log_retention_days" {
  description = "Days to keep the logs, e.g. 7, 30 or 90."
  type        = number
}
