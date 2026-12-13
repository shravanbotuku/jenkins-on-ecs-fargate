output "state_bucket_name" {
  description = "Name of the state bucket. Pass it to the platform stack when running terraform init."
  value       = aws_s3_bucket.state.bucket
}

output "plan_role_arn" {
  description = "Role for pull request plans. Save it as the repository variable AWS_PLAN_ROLE_ARN_<ENV>."
  value       = aws_iam_role.plan.arn
}

output "apply_role_arn" {
  description = "Role for apply, destroy and image builds. Save it as the variable AWS_APPLY_ROLE_ARN of the GitHub environment."
  value       = aws_iam_role.apply.arn
}
