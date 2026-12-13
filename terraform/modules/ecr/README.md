# ECR module

Creates private image repositories from a list of names. Every repository gets
the same rules:

- **Immutable tags**: a pushed tag always points to the same image.
- **Scan on push**: each image is checked for known vulnerabilities.
- **KMS encryption** with the key you pass in.
- **Lifecycle policy**: untagged images are deleted after 7 days; only the newest 30 images are kept.

To add a repository, add its name to `repositories`.

```hcl
module "ecr" {
  source       = "../modules/ecr"
  name_prefix  = "jenkins-cicd"
  repositories = ["jenkins-controller", "jenkins-agent"]
  kms_key_arn  = module.kms.key_arns["shared"]
}
```
