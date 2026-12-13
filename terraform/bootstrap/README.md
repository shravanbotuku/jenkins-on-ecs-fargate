# bootstrap

Creates everything that must exist **before CI can run Terraform**: the S3 bucket
that holds state, and the GitHub Actions trust and roles. Run it **once per AWS
account**, from a laptop. It is the last thing applied locally; every other stack is
planned and applied through GitHub Actions.

Why it is separate: a stack cannot store its state in a bucket that it has not
created yet, and CI cannot log in to AWS before its roles exist. So this stack keeps
its own state in a local file (`terraform.tfstate`, gitignored).

## Files

| File | What it does |
|---|---|
| `state_bucket.tf` | The S3 bucket for Terraform state |
| `github_oidc.tf` | Trust for GitHub Actions, and the `plan` and `apply` roles |
| `variables.tf`, `params/<env>/terraform.tfvars` | Settings; no defaults, every value is in the params file |
| `outputs.tf` | Bucket name and role ARNs |

## State bucket

| Setting | Why |
|---|---|
| Name `<name>-tfstate-<account-id>` | The account ID makes the name globally unique and is never written in Git. |
| Versioning, old versions expire after `noncurrent_version_days` | A bad state write can be rolled back; the bucket does not grow forever. |
| Encryption with the S3-managed key | The platform KMS key does not exist yet when the bucket is created. |
| Public access fully blocked, ACLs off | State files can contain secrets. |
| Policy denying non-HTTPS requests | Nothing travels in plain text. |
| `prevent_destroy` | `terraform destroy` fails on purpose, so state cannot be lost by accident. |

## GitHub Actions access (no stored AWS keys)

For each workflow run, GitHub signs a short-lived token. AWS checks it against the trust
rules and returns temporary credentials. No access key is stored anywhere.

An account can have only one GitHub OIDC provider, so `create_github_oidc_provider` decides whether
this stack creates it (`true`, fresh account) or reuses the existing one (`false`).

| Role | Used by | Who can assume it | Permissions |
|---|---|---|---|
| `<name>-github-plan` | Plan on pull requests, and the plan step of the manual apply | Only pull requests in this repository (forks get no token) and manual runs on `main` | `ReadOnlyAccess` |
| `<name>-github-apply` | Manual apply | Only jobs in the GitHub Environment `dev`, which needs a reviewer's approval | `AdministratorAccess` |

Limit: `AdministratorAccess` is wide on purpose, because Terraform creates VPCs, KMS keys and IAM
roles. The approval gate and the trust rule are what protect it. Production would use a narrower
policy per stack and a separate account.

## Use

Log in with an AWS profile for the target account, then, from this folder:

```powershell
$env:AWS_PROFILE = "<your-profile>"
terraform init
terraform apply -var-file=params/dev/terraform.tfvars
```

Then, in GitHub (**Settings**):

1. **Environments**: create `dev`, add yourself as required reviewer, and limit it to the `main` branch.
2. **Secrets and variables, Actions, Variables**: add `AWS_PLAN_ROLE_ARN` and `AWS_APPLY_ROLE_ARN` from the outputs, and
   `TF_STATE_BUCKET` from `state_bucket_name`.

Keep the local `terraform.tfstate` file of this stack somewhere safe. If it is lost, the resources
still exist and can be brought back with `terraform import`.

To check the code without any AWS access:

```powershell
terraform init -backend=false
terraform validate
```
