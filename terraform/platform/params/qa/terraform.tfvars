# Settings for the qa Jenkins. Each environment has its own AWS account.
# Safe to commit: no account IDs or secrets.
environment = "qa"
region      = "us-east-1"
name        = "jenkins-cicd"

vpc_cidr           = "10.30.0.0/16"
single_nat_gateway = true # one NAT gateway: cheaper, but a single point of failure

ecr_repositories = ["jenkins-controller", "jenkins-agent"]
ecr_force_delete = true # qa images can be rebuilt

log_retention_days = 30 # a month of logs for test runs

jenkins_hostname         = "jenkins-qa.shravanbotuku.dev"
image_tag                = "v1"
controller_desired_count = 0 # set to 1 once the images are pushed

agent_capacity_provider = "FARGATE_SPOT" # cheaper; a stopped build can be retried
