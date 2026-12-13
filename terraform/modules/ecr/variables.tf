variable "name_prefix" {
  description = "Prefix for every repository name, e.g. \"jenkins-cicd\" gives \"jenkins-cicd/jenkins-agent\"."
  type        = string
}

variable "repositories" {
  description = "Repository names to create, without the prefix. Add a name here to add a repository."
  type        = list(string)
}

variable "kms_key_arn" {
  description = "KMS key that encrypts the images."
  type        = string
}

variable "force_delete" {
  description = "Let terraform destroy delete repositories that still hold images."
  type        = bool
  default     = false
}
