module "network" {
  source = "../modules/network"

  name               = var.name
  vpc_cidr           = var.vpc_cidr
  single_nat_gateway = var.single_nat_gateway

  # Flow logs are encrypted with this environment's key (kms.tf).
  flow_log_kms_key_arn = aws_kms_key.platform.arn
}

module "ecr" {
  source = "../modules/ecr"

  name_prefix  = var.name
  repositories = var.ecr_repositories
  kms_key_arn  = aws_kms_key.platform.arn
  force_delete = var.ecr_force_delete
}
