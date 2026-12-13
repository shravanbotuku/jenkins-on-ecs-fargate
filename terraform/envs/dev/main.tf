module "network" {
  source = "../../modules/network"

  name = var.name

  # Flow logs are encrypted with the platform key from kms.tf.
  flow_log_kms_key_arn = aws_kms_key.platform.arn
}

module "ecr" {
  source = "../../modules/ecr"

  name_prefix  = var.name
  repositories = var.ecr_repositories
  kms_key_arn  = aws_kms_key.platform.arn

  # dev is torn down after each session, so destroy may delete repos that hold images.
  force_delete = true
}
