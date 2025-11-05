# Input variable declarations with validation

variable "project_name" {
  description = "Project name for resource naming and tagging"
  type        = string
  default     = "nginx-alb"

  validation {
    condition     = can(regex("^[a-z0-9-]+$", var.project_name))
    error_message = "Project name must contain only lowercase letters, numbers, and hyphens."
  }
}

variable "environment" {
  description = "Deployment environment (dev, staging, prod)"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "vpc_cidr" {
  description = "VPC CIDR block for the network"
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "VPC CIDR must be a valid IPv4 CIDR block."
  }
}

variable "instance_type" {
  description = "EC2 instance type for nginx web servers"
  type        = string
  default     = "t3.small"

  validation {
    condition     = can(regex("^t3\\.(micro|small|medium|large)$", var.instance_type))
    error_message = "Instance type must be a valid t3 instance type (micro, small, medium, or large)."
  }
}

variable "instance_count" {
  description = "Number of EC2 instances to deploy (one per AZ)"
  type        = number
  default     = 3

  validation {
    condition     = var.instance_count >= 1 && var.instance_count <= 3
    error_message = "Instance count must be between 1 and 3 (matching available AZs)."
  }
}

variable "enable_https" {
  description = "Enable HTTPS listener on ALB (requires domain_name and ACM certificate)"
  type        = bool
  default     = false
}

variable "domain_name" {
  description = "Domain name for ACM certificate (required if enable_https is true)"
  type        = string
  default     = ""

  validation {
    condition     = var.enable_https == false || (var.enable_https == true && length(var.domain_name) > 0)
    error_message = "Domain name must be provided when HTTPS is enabled."
  }
}

variable "alb_access_logs_enabled" {
  description = "Enable ALB access logs to S3 bucket"
  type        = bool
  default     = true
}

variable "vpc_flow_logs_enabled" {
  description = "Enable VPC Flow Logs to CloudWatch"
  type        = bool
  default     = true
}

variable "enable_deletion_protection" {
  description = "Enable deletion protection on ALB"
  type        = bool
  default     = false
}
