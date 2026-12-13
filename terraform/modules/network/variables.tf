variable "name" {
  description = "Name prefix for every resource, e.g. \"jenkins-cicd\"."
  type        = string
}

variable "vpc_cidr" {
  description = "IP range of the VPC. Must be a /16, e.g. \"10.20.0.0/16\"."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && endswith(var.vpc_cidr, "/16")
    error_message = "vpc_cidr must be a valid /16 range."
  }
}

variable "single_nat_gateway" {
  description = "true: one NAT gateway for both zones (cheaper). false: one per zone (keeps working if a zone fails)."
  type        = bool
}

variable "flow_log_kms_key_arn" {
  description = "KMS key that encrypts the flow logs."
  type        = string
}

variable "flow_log_retention_days" {
  description = "Days to keep the flow logs."
  type        = number
  default     = 365
}
