# Complete settings for the dev bootstrap. Safe to commit: no account IDs or secrets.
region = "us-east-1"
name   = "jenkins-cicd"

noncurrent_version_days = 90 # keep three months of old state versions for rollback

# As GitHub writes it in the token subject: owner@owner-id/repo@repo-id (the IDs are public).
github_repository           = "shravanbotuku@358654615/jenkins-on-ecs-fargate@1471339521"
github_environment          = "dev"
create_github_oidc_provider = false # this account already has one; set true in a fresh account
