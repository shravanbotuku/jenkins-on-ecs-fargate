data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# One customer-managed key per name. Using our own keys (not the AWS default)
# means we control each key policy and every use is recorded in CloudTrail.
# Separate keys per environment mean a role allowed to decrypt "qa" data
# cannot decrypt "prod" data.
resource "aws_kms_key" "key" {
  for_each = toset(var.keys)

  description             = "${var.name_prefix}-${each.key}"
  enable_key_rotation     = true
  deletion_window_in_days = 7 # the minimum, so teardown finishes quickly
  policy                  = data.aws_iam_policy_document.key_policy.json
}

resource "aws_kms_alias" "alias" {
  for_each = aws_kms_key.key

  name          = "alias/${var.name_prefix}-${each.key}"
  target_key_id = each.value.key_id
}

data "aws_iam_policy_document" "key_policy" {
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
