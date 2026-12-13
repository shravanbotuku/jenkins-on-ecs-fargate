data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# One KMS key for each name in the list. A separate key per environment means a
# role that can decrypt "qa" data cannot decrypt "prod" data.
resource "aws_kms_key" "key" {
  for_each = toset(var.keys)

  description             = "${var.name_prefix}-${each.key}"
  enable_key_rotation     = true
  deletion_window_in_days = 7 # the shortest wait AWS allows
  policy                  = data.aws_iam_policy_document.key_policy.json
}

resource "aws_kms_alias" "alias" {
  for_each = aws_kms_key.key

  name          = "alias/${var.name_prefix}-${each.key}"
  target_key_id = each.value.key_id
}

# In a key policy, "*" as the resource means "this key".
data "aws_iam_policy_document" "key_policy" {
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
      identifiers = ["logs.${data.aws_region.current.region}.amazonaws.com"]
    }

    condition {
      test     = "ArnLike"
      variable = "kms:EncryptionContext:aws:logs:arn"
      values   = ["arn:aws:logs:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:log-group:*"]
    }
  }
}
