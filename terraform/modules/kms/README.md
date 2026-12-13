# KMS module

Creates one customer-managed KMS key per name in `keys`. Every key has yearly
rotation and a short policy: IAM in the account decides who may use it, and
CloudWatch Logs may use it for this account's log groups only.

Use separate keys for separate trust levels, for example one `shared`
key plus one key per build environment, so access to `qa` data never implies
access to `prod` data.

```hcl
module "kms" {
  source      = "../modules/kms"
  name_prefix = "jenkins-cicd"
  keys        = ["shared", "qa", "prod"]   # aliases: alias/jenkins-cicd-shared, alias/jenkins-cicd-qa, ...
}

# module.kms.key_arns["qa"]
```
