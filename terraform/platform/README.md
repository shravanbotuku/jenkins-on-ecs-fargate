# platform root stack

The one deployable stack. It calls the reusable modules in `../modules`.
Each environment (`dev`, `qa`, `prod`) is one deployment of this same code, in its own
AWS account, with its own values in `params/<env>/`. Each deployment is one complete Jenkins.

| File | What it does |
|---|---|
| `main.tf` | Calls the `network` and `ecr` modules |
| `kms.tf` | One KMS key for this environment: logs, EFS, images, flow logs |
| `ecs.tf` | The ECS cluster (Fargate and Fargate Spot) and the log groups for the controller and agents |
| `security_groups.tf` | Who can talk to whom: load balancer, controller, agents and EFS |
| `efs.tf` | Encrypted disk for `JENKINS_HOME`, with an access point |
| `cloudmap.tf` | Private DNS name, so agents find the controller on port 50000 |
| `alb.tf` | Certificate (ACM), load balancer, HTTPS listener and HTTP redirect |
| `iam.tf` | Roles: ECS execution, controller (starts and stops agents), agent (reads this environment's secrets), deploy |
| `controller.tf` | The Jenkins controller task and service. Its environment variables tell Jenkins which environment it is. |
| `variables.tf` | The settings of an environment. None has a default: every value comes from `params/<env>/terraform.tfvars` |
| `providers.tf` | Region and default tags |
| `outputs.tf` | IDs that later steps use |
| `backend.tf` | Empty S3 backend; the settings come from the params folder |
| `versions.tf`, `.terraform.lock.hcl` | Pinned Terraform and provider versions |

`params/<env>/` holds `terraform.tfvars` (every setting of the environment) and
`backend.tfvars` (state location). Neither contains account IDs or secrets.
To add an environment, copy a params folder and change the values.

## Use

Nothing is applied automatically. These commands only plan. Run them from this folder:

```powershell
terraform init -backend-config=params/<env>/backend.tfvars -backend-config="bucket=<your-state-bucket>"
terraform plan -var-file=params/<env>/terraform.tfvars
```

To check the code without any AWS access:

```powershell
terraform init -backend=false
terraform validate
```

## Cloudflare records

The DNS zone is on Cloudflare, so two records are created by hand
(set both to **DNS only**, not proxied). The apply prints both in the
`cloudflare_dns_records` output.

1. **Certificate validation CNAME.** The first apply waits for it (up to 30 minutes).
   Open the certificate in the ACM console, copy the CNAME name and value, and add them in Cloudflare.
   ACM gives the same record each time, so you add it only once.
2. **Jenkins CNAME** (e.g. `jenkins`, `jenkins-qa`) pointing to the load balancer name. The name changes on every apply,
   so update this record each time.

Jenkins starts only when `controller_desired_count` is `1` and the images are pushed (see the root README).
