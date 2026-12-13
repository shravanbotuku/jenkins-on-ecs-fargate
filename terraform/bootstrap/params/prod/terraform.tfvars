# Settings for the bootstrap of the prod account. Safe to commit: no account IDs or secrets.
region = "us-east-1"
name   = "jenkins-cicd"

noncurrent_version_days = 90 # keep three months of old state versions for rollback

# As GitHub writes it in the token subject: owner@owner-id/repo@repo-id (the IDs are public).
github_repository           = "shravanbotuku@358654615/jenkins-on-ecs-fargate@1471339521"
github_environment          = "prod"
create_github_oidc_provider = true # a new account has no GitHub provider yet
