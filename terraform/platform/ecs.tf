# The cluster that runs Jenkins and its build agents.
# It uses Fargate only, so there are no servers to manage.
resource "aws_ecs_cluster" "cluster" {
  #checkov:skip=CKV_AWS_65:Container Insights bills per metric, and the logs are enough here.
  name = var.name
}

# FARGATE is normal capacity. FARGATE_SPOT is cheaper, but AWS can take it back
# on short notice. That is fine for build agents (a build can be retried), but
# not for the Jenkins controller.
resource "aws_ecs_cluster_capacity_providers" "capacity" {
  cluster_name       = aws_ecs_cluster.cluster.name
  capacity_providers = ["FARGATE", "FARGATE_SPOT"]

  # Tasks that do not pick a provider use normal Fargate. The agents will ask for Spot.
  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
  }
}

# Separate log groups, so controller logs and agent logs are not mixed.
resource "aws_cloudwatch_log_group" "controller" {
  name              = "/ecs/${var.name}/controller"
  retention_in_days = var.log_retention_days
  kms_key_id        = module.kms.key_arns["shared"]
}

resource "aws_cloudwatch_log_group" "agents" {
  name              = "/ecs/${var.name}/agents"
  retention_in_days = var.log_retention_days
  kms_key_id        = module.kms.key_arns["shared"]
}
