# Lets GitHub Actions run Terraform in this account without any stored access key.
# GitHub signs a short-lived token for every workflow run; AWS checks the token
# against the trust rules below and hands out temporary credentials.

# An account can hold only ONE OIDC provider per URL, and other roles may already
# depend on it. So we either create it (fresh account) or look up the existing one,
# and never manage a provider we did not create.
resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_github_oidc_provider ? 1 : 0

  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_openid_connect_provider" "github" {
  count = var.create_github_oidc_provider ? 0 : 1

  url = "https://token.actions.githubusercontent.com"
}

locals {
  github_oidc_provider_arn = var.create_github_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn
}

# --- plan role: read-only, used by pull requests ---

data "aws_iam_policy_document" "github_plan_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.github_oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Only two kinds of run: a pull request in this repository (the plan comment),
    # or a manual run on main (the plan that is shown before an apply is approved).
    # Pull requests from forks get no token at all, so strangers cannot use this role.
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${var.github_repository}:pull_request",
        "repo:${var.github_repository}:ref:refs/heads/main",
      ]
    }
  }
}

resource "aws_iam_role" "plan" {
  name               = "${var.name}-github-plan"
  assume_role_policy = data.aws_iam_policy_document.github_plan_trust.json
}

# A plan only reads. The workflow runs it with -lock=false, so even the
# state lock file needs no write access.
resource "aws_iam_role_policy_attachment" "plan_read_only" {
  role       = aws_iam_role.plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# --- apply role: can change the account, used only after manual approval ---

data "aws_iam_policy_document" "github_apply_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.github_oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Only jobs that run in the GitHub Environment, which requires a reviewer's
    # approval (and is limited to the main branch in the repository settings).
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_repository}:environment:${var.github_environment}"]
    }
  }
}

resource "aws_iam_role" "apply" {
  name               = "${var.name}-github-apply"
  assume_role_policy = data.aws_iam_policy_document.github_apply_trust.json
}

# Terraform creates VPCs, KMS keys, IAM roles and more, so this role needs wide
# permissions. The approval gate and the trust rule above are what protect it.
# A production setup would narrow this to the services each stack uses.
resource "aws_iam_role_policy_attachment" "apply_administrator" {
  role       = aws_iam_role.apply.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}
