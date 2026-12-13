# Inputs for the dev deployment. Safe to commit: no account IDs or secrets here.
region = "us-east-1"
name   = "platform"

# Add one name per environment when its secrets need their own key, e.g. "qa", "prod".
kms_keys = ["shared"]

ecr_repositories = ["jenkins-controller", "jenkins-agent"]
