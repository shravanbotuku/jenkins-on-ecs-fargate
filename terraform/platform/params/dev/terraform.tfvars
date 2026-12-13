# Settings for the dev Jenkins. Each environment has its own AWS account.
# Safe to commit: no account IDs or secrets.
environment = "dev"
region      = "us-east-1"
name        = "jenkins-cicd"

vpc_cidr           = "10.20.0.0/16"
single_nat_gateway = true # one NAT gateway: cheaper, but a single point of failure

ecr_repositories = ["jenkins-controller", "jenkins-agent"]
ecr_force_delete = true # dev is torn down after each session

log_retention_days = 7 # dev is torn down often, so a week is enough

jenkins_hostname         = "jenkins.shravanbotuku.dev"
image_tag                = "v1"
controller_desired_count = 0 # set to 1 once the images are pushed

agent_capacity_provider = "FARGATE_SPOT" # cheaper; a stopped build can be retried
