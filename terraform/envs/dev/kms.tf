# One customer-managed key for the platform: flow logs and ECR now,
# EFS and Secrets Manager in later steps. Our own key (instead of the AWS default)
# means we control its policy and every use is recorded in CloudTrail.

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

resource "aws_kms_key" "platform" {
  description             = "${var.name}: encrypts logs, images, EFS and secrets"
  enable_key_rotation     = true
  deletion_window_in_days = 7 # the minimum, so dev teardown finishes quickly
  policy                  = data.aws_iam_policy_document.kms.json
}

resource "aws_kms_alias" "platform" {
  name          = "alias/${var.name}"
  target_key_id = aws_kms_key.platform.key_id
}

data "aws_iam_policy_document" "kms" {
  # In a key policy, resource "*" means "this key", not every key.

  # Let IAM in this account decide who may use the key. Without this
  # statement the key could become impossible to manage.
  statement {
    sid       = "AccountAdmin"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
  }

  # CloudWatch Logs is an AWS service, not an IAM user or role in this account,
  # so it needs its own permission. The condition limits it to log groups in
  # this account and region.
  statement {
    sid       = "CloudWatchLogs"
    actions   = ["kms:Encrypt*", "kms:Decrypt*", "kms:ReEncrypt*", "kms:GenerateDataKey*", "kms:Describe*"]
    resources = ["*"]

    principals {
      type        = "Service"
      identifiers = ["logs.${data.aws_region.current.region}.amazonaws.com"]
    }

    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:aws:logs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:log-group:*"]
    }
  }
}
