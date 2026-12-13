output "key_arns" {
  description = "ARN of each key, keyed by the name you gave it."
  value       = { for k, key in aws_kms_key.this : k => key.arn }
}
