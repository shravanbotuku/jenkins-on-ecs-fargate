module "kms" {
  source = "../modules/kms"

  name_prefix = var.name
  keys        = var.kms_keys
}

module "network" {
  source = "../modules/network"

  name               = var.name
  vpc_cidr           = var.vpc_cidr
  single_nat_gateway = var.single_nat_gateway

  # Flow logs are encrypted with the shared key.
  flow_log_kms_key_arn = module.kms.key_arns["shared"]
}

module "ecr" {
  source = "../modules/ecr"

  name_prefix  = var.name
  repositories = var.ecr_repositories
  kms_key_arn  = module.kms.key_arns["shared"]
  force_delete = var.ecr_force_delete
}
