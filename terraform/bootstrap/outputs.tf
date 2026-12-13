output "state_bucket_name" {
  description = "Pass this to the platform stack: terraform init -backend-config=\"bucket=<this value>\"."
  value       = aws_s3_bucket.state.bucket
}

output "plan_role_arn" {
  description = "Role for pull-request plans. Store it as the GitHub repository variable AWS_PLAN_ROLE_ARN."
  value       = aws_iam_role.plan.arn
}

output "apply_role_arn" {
  description = "Role for the manual apply. Store it as the GitHub repository variable AWS_APPLY_ROLE_ARN."
  value       = aws_iam_role.apply.arn
}
