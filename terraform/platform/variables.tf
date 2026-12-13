# No defaults: every value comes from params/<env>/terraform.tfvars,
# so one file shows all the settings of an environment.

variable "region" {
  description = "AWS region for every resource in this stack."
  type        = string
}

variable "name" {
  description = "Name prefix for every resource, e.g. \"jenkins-cicd\"."
  type        = string
}

variable "vpc_cidr" {
  description = "IP range of the VPC. Must be a /16."
  type        = string
}

variable "single_nat_gateway" {
  description = "true: one NAT gateway (cheaper). false: one per zone."
  type        = bool
}

variable "ecr_repositories" {
  description = "Image repositories to create."
  type        = list(string)
}

variable "ecr_force_delete" {
  description = "true: destroy also deletes repositories that still hold images. Fine for dev, not for prod."
  type        = bool
}

variable "log_retention_days" {
  description = "Days to keep the logs, e.g. 7, 30 or 90."
  type        = number
}

variable "environment" {
  description = "The environment this Jenkins serves. Each environment has its own Jenkins and its own AWS account."
  type        = string

  validation {
    condition     = contains(["dev", "qa", "prod"], var.environment)
    error_message = "environment must be dev, qa or prod."
  }
}

variable "jenkins_hostname" {
  description = "Address where Jenkins is served, e.g. \"jenkins.example.com\"."
  type        = string
}

variable "image_tag" {
  description = "Tag of the controller and agent images to run."
  type        = string
}

variable "controller_desired_count" {
  description = "Number of controller tasks: 1 to run Jenkins, 0 to stop it. Keep it 0 until the images are pushed."
  type        = number
}

variable "agent_capacity_provider" {
  description = "Where build agents run: FARGATE_SPOT (cheaper, AWS can stop a task) or FARGATE."
  type        = string

  validation {
    condition     = contains(["FARGATE", "FARGATE_SPOT"], var.agent_capacity_provider)
    error_message = "agent_capacity_provider must be FARGATE or FARGATE_SPOT."
  }
}
