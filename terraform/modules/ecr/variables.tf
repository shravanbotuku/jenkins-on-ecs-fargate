variable "name_prefix" {
  description = "Prefix for every repository name, e.g. \"jenkins-cicd\"."
  type        = string
}

variable "repositories" {
  description = "Repository names to create, without the prefix."
  type        = list(string)
}

variable "kms_key_arn" {
  description = "KMS key that encrypts the images."
  type        = string
}

variable "force_delete" {
  description = "true: destroy also deletes repositories that still hold images."
  type        = bool
  default     = false
}
