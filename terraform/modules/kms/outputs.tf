output "key_arns" {
  description = "ARN of each key, by name."
  value       = { for k, key in aws_kms_key.key : k => key.arn }
}
