# dev root stack

The deployable entry point for the dev AWS account (us-east-1). It calls the
reusable modules and adds the shared KMS key. To deploy into another account,
copy this folder (for example to `envs/prod`) and give it its own state.

| File | What it does |
|---|---|
| `main.tf` | Calls the `network` and `ecr` modules |
| `kms.tf` | One platform KMS key with yearly rotation, and its key policy |
| `providers.tf` | Region and default tags |
| `variables.tf` | `region`, `name`, `ecr_repositories` |
| `outputs.tf` | IDs that later steps use |
| `versions.tf` | Terraform and AWS provider versions |
| `.terraform.lock.hcl` | Exact provider version and checksums (committed) |
| `backend.tf.example` | S3 remote state template |
| `terraform.tfvars.example` | Example inputs |

## Use

Nothing is applied automatically. These commands only plan:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars   # optional overrides
Copy-Item backend.tf.example backend.tf                # optional remote state
terraform init
terraform plan
```

<!-- BEGIN_TF_DOCS -->
<!-- END_TF_DOCS -->
