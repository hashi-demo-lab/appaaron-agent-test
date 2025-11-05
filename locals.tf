# Local values for common configurations
locals {
  # Availability zones for ap-southeast-2
  azs = ["ap-southeast-2a", "ap-southeast-2b", "ap-southeast-2c"]

  # Common tags applied to all resources
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Repository  = "appaaron-agent-test"
    Feature     = "001-ec2-nginx-alb"
  }

  # Availability zone to index mapping for subnet selection
  az_index = {
    "ap-southeast-2a" = 0
    "ap-southeast-2b" = 1
    "ap-southeast-2c" = 2
  }
}
