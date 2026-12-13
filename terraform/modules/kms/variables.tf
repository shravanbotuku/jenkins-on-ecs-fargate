variable "name_prefix" {
  description = "Prefix for every key alias, e.g. \"jenkins-cicd\"."
  type        = string
}

variable "keys" {
  description = "Key names to create, one KMS key each, e.g. [\"shared\", \"qa\", \"prod\"]."
  type        = list(string)
}
