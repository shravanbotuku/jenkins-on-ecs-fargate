output "repository_urls" {
  description = "URL of each repository, by short name."
  value       = { for k, r in aws_ecr_repository.repository : k => r.repository_url }
}

output "repository_arns" {
  description = "ARN of each repository, by short name."
  value       = { for k, r in aws_ecr_repository.repository : k => r.arn }
}
