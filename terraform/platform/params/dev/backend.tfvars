# Remote state settings for dev. The bucket name is passed on the command line.
key          = "jenkins-on-ecs-fargate/dev/terraform.tfstate"
region       = "us-east-1"
encrypt      = true
use_lockfile = true # S3 native locking (Terraform 1.10+); no DynamoDB table needed
