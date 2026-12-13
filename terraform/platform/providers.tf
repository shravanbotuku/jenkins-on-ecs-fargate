provider "aws" {
  region = var.region

  # Tags added to every resource, so everything this stack created is easy to find.
  default_tags {
    tags = {
      Project   = "jenkins-on-ecs-fargate"
      ManagedBy = "terraform"
    }
  }
}
