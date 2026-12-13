# Complete settings for the dev bootstrap. Safe to commit: no account IDs or secrets.
region = "us-east-1"
name   = "jenkins-cicd"

noncurrent_version_days = 90 # keep three months of old state versions for rollback

github_repository           = "shravanbotuku/jenkins-on-ecs-fargate"
github_environment          = "dev"
create_github_oidc_provider = false # this account already has one; set true in a fresh account
