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

output "kms_key_arn" {
  description = "ARN of this environment's KMS key."
  value       = aws_kms_key.platform.arn
}

output "ecr_repository_urls" {
  description = "Push/pull URL of each image repository."
  value       = module.ecr.repository_urls
}

output "ecs_cluster_name" {
  description = "Name of the ECS cluster."
  value       = aws_ecs_cluster.cluster.name
}

output "jenkins_url" {
  description = "Address of Jenkins."
  value       = "https://${var.jenkins_hostname}"
}

output "cloudflare_dns_records" {
  description = "The two DNS records to create by hand in Cloudflare (DNS only, not proxied)."
  value = {
    certificate_validation = {
      type  = "CNAME"
      name  = tolist(aws_acm_certificate.jenkins.domain_validation_options)[0].resource_record_name
      value = tolist(aws_acm_certificate.jenkins.domain_validation_options)[0].resource_record_value
    }
    jenkins = {
      type  = "CNAME"
      name  = var.jenkins_hostname
      value = aws_lb.jenkins.dns_name
    }
  }
}
