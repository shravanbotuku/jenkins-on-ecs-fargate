# Remote state settings for qa. The bucket (in the qa account) is passed on the command line.
key          = "jenkins-on-ecs-fargate/qa/terraform.tfstate"
region       = "us-east-1"
encrypt      = true
use_lockfile = true # S3 native locking (Terraform 1.10+); no DynamoDB table needed
