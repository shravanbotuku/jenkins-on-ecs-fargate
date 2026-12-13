module "kms" {
  source = "../modules/kms"

  name_prefix = var.name
  keys        = var.kms_keys
}

module "network" {
  source = "../modules/network"

  name = var.name

  # Flow logs are encrypted with the shared key.
  flow_log_kms_key_arn = module.kms.key_arns["shared"]
}

module "ecr" {
  source = "../modules/ecr"

  name_prefix  = var.name
  repositories = var.ecr_repositories
  kms_key_arn  = module.kms.key_arns["shared"]

  # Torn down after each session, so destroy may delete repos that hold images.
  force_delete = true
}
