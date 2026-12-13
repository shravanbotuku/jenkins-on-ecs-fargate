variable "name" {
  description = "Name prefix for every resource, e.g. \"platform\"."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.name))
    error_message = "name must be 2-21 lowercase letters, digits or hyphens, starting with a letter."
  }
}

variable "vpc_cidr" {
  description = "VPC CIDR block. Must be a /16; subnets are carved from it with a fixed layout (see README)."
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && endswith(var.vpc_cidr, "/16")
    error_message = "vpc_cidr must be a valid /16 CIDR block."
  }
}

variable "single_nat_gateway" {
  description = "true = one NAT gateway shared by all AZs (cheaper, single point of failure). false = one NAT per AZ."
  type        = bool
  default     = true
}

variable "enable_database_subnets" {
  description = "Create the isolated database subnet tier (no internet route) and an RDS subnet group."
  type        = bool
  default     = true
}

variable "enable_interface_endpoints" {
  description = "Create interface VPC endpoints (billed per hour per AZ). The S3 gateway endpoint is always created because it is free."
  type        = bool
  default     = false
}

variable "interface_endpoints" {
  description = "AWS service short names for interface endpoints, used when enable_interface_endpoints is true."
  type        = list(string)
  default     = ["ecr.api", "ecr.dkr", "logs", "secretsmanager", "sts", "ecs"]
}

variable "enable_flow_logs" {
  description = "Send VPC Flow Logs (all traffic) to CloudWatch Logs."
  type        = bool
  default     = true
}

variable "flow_log_retention_days" {
  description = "Retention for the flow log group, in days."
  type        = number
  default     = 365
}

variable "flow_log_kms_key_arn" {
  description = "KMS key ARN to encrypt the flow log group. The root passes the shared key; null uses CloudWatch's default encryption."
  type        = string
  default     = null
}

variable "tags" {
  description = "Extra tags merged onto every resource (the provider's default_tags still apply)."
  type        = map(string)
  default     = {}
}
