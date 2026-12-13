# Complete settings for the dev deployment. Safe to commit: no account IDs or secrets.
region = "us-east-1"
name   = "jenkins-cicd"

vpc_cidr           = "10.20.0.0/16"
single_nat_gateway = true # one NAT gateway: cheaper, but a single point of failure

# Add one name per environment when its secrets need their own key, e.g. "qa", "prod".
kms_keys = ["shared"]

ecr_repositories = ["jenkins-controller", "jenkins-agent"]
ecr_force_delete = true # dev is torn down after each session; keep false anywhere images matter

log_retention_days = 7 # dev is torn down often, so a week is enough
