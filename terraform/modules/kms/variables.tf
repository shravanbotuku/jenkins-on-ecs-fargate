variable "name_prefix" {
  description = "Prefix for every key alias, e.g. \"platform\" gives \"alias/platform-qa\"."
  type        = string
}

variable "keys" {
  description = "Key names to create, one KMS key each, e.g. [\"platform\", \"qa\", \"prod\"]. Add a name to add a key."
  type        = list(string)
}
