output "repository_urls" {
  description = "Push/pull URL of each repository, keyed by the short name."
  value       = { for k, r in aws_ecr_repository.this : k => r.repository_url }
}

output "repository_arns" {
  description = "ARN of each repository, keyed by the short name (used later in IAM pull policies)."
  value       = { for k, r in aws_ecr_repository.this : k => r.arn }
}
