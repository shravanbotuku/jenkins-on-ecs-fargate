provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = "jenkins-on-ecs-fargate"
      ManagedBy = "terraform"
    }
  }
}
