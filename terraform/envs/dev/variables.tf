variable "region" {
  description = "AWS region for every resource in this stack."
  type        = string
  default     = "us-east-1"
}

variable "name" {
  description = "Name prefix for every resource."
  type        = string
  default     = "platform"
}

variable "ecr_repositories" {
  description = "Image repositories to create. Add a name to add a repository."
  type        = list(string)
  default     = ["jenkins-controller", "jenkins-agent"]
}
