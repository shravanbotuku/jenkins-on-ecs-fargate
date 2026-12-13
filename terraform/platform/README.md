# platform root stack

The one deployable stack. It calls the reusable modules in `../modules`.
Each environment is the same code with its own values in `params/<env>/`,
so adding an environment means adding a params folder, not copying code.

| File | What it does |
|---|---|
| `main.tf` | Calls the `kms`, `network` and `ecr` modules |
| `variables.tf` | `region`, `name`, `kms_keys`, `ecr_repositories` |
| `providers.tf` | Region and default tags |
| `outputs.tf` | IDs that later steps use |
| `backend.tf` | Empty S3 backend; the settings come from the params folder |
| `versions.tf`, `.terraform.lock.hcl` | Pinned Terraform and provider versions |

`params/<env>/` holds `terraform.tfvars` (inputs) and `backend.tfvars`
(state location). Neither contains account IDs or secrets.

## Use

Nothing is applied automatically. These commands only plan. Run them from this folder:

```powershell
terraform init -backend-config=params/dev/backend.tfvars -backend-config="bucket=<your-state-bucket>"
terraform plan -var-file=params/dev/terraform.tfvars
```

To check the code without any AWS access:

```powershell
terraform init -backend=false
terraform validate
```
