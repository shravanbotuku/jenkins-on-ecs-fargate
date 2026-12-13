provider "aws" {
  region = var.region

  # Added to every taggable resource, so cost reports and the teardown check
  # can find everything this stack created.
  default_tags {
    tags = {
      Project   = "jenkins-on-ecs-fargate"
      ManagedBy = "terraform"
    }
  }
}
