# One KMS key for this environment. It encrypts the logs, the Jenkins disk (EFS),
# the images (ECR) and the VPC flow logs. Each environment has its own account,
# so it also has its own key.
resource "aws_kms_key" "platform" {
  description             = var.name
  enable_key_rotation     = true
  deletion_window_in_days = 7 # the shortest wait AWS allows
  policy                  = data.aws_iam_policy_document.kms.json
}

resource "aws_kms_alias" "platform" {
  name          = "alias/${var.name}"
  target_key_id = aws_kms_key.platform.key_id
}

# In a key policy, "*" as the resource means "this key".
data "aws_iam_policy_document" "kms" {
  # Lets IAM in this account decide who can use the key.
  # Without this statement, nobody could manage the key.
  statement {
    sid       = "AccountAdmin"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
  }

  # Lets CloudWatch Logs encrypt log groups with this key.
  # CloudWatch is an AWS service, so it needs its own statement.
  # The condition limits it to log groups in this account and region.
  statement {
    sid       = "CloudWatchLogs"
    actions   = ["kms:Encrypt*", "kms:Decrypt*", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:Describe*"]
    resources = ["*"]

    principals {
      type        = "Service"
      identifiers = ["logs.${var.region}.amazonaws.com"]
    }

    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:aws:logs:${var.region}:${data.aws_caller_identity.current.account_id}:log-group:*"]
    }
  }
}
