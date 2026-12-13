# Settings for the prod Jenkins. Each environment has its own AWS account.
# Safe to commit: no account IDs or secrets.
environment = "prod"
region      = "us-east-1"
name        = "jenkins-cicd"

vpc_cidr           = "10.40.0.0/16"
single_nat_gateway = false # one NAT gateway per zone, so one zone failing does not stop builds

ecr_repositories = ["jenkins-controller", "jenkins-agent"]
ecr_force_delete = false # never delete prod images by accident

log_retention_days = 90 # three months of logs

jenkins_hostname         = "jenkins-prod.shravanbotuku.dev"
image_tag                = "v1"
controller_desired_count = 0 # set to 1 once the images are pushed

agent_capacity_provider = "FARGATE" # prod builds must not be stopped by AWS
