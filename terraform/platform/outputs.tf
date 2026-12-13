output "vpc_id" {
  description = "ID of the VPC."
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs, where the ALB will run."
  value       = module.network.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs, where the controller and agents will run."
  value       = module.network.private_subnet_ids
}

output "shared_kms_key_arn" {
  description = "ARN of the shared KMS key."
  value       = module.kms.key_arns["shared"]
}

output "ecr_repository_urls" {
  description = "Push/pull URL of each image repository."
  value       = module.ecr.repository_urls
}

output "ecs_cluster_name" {
  description = "Name of the ECS cluster."
  value       = aws_ecs_cluster.cluster.name
}
