variable "region" {
  description = "AWS region for every resource in this stack."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for every resource."
  type        = string
  default     = "platform"
}

variable "kms_keys" {
  description = "KMS keys to create. Must include \"shared\" (flow logs, images). Add one name per environment when its secrets need their own key."
  type        = list(string)
  default     = ["shared"]

  validation {
    condition     = contains(var.kms_keys, "shared")
    error_message = "kms_keys must include \"shared\"."
  }
}

variable "ecr_repositories" {
  description = "Image repositories to create. Add a name to add a repository."
  type        = list(string)
  default     = ["jenkins-controller", "jenkins-agent"]
}
