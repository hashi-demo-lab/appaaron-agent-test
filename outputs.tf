# Output declarations for downstream consumption

# VPC Outputs
output "vpc_id" {
  description = "VPC identifier"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "List of public subnet IDs for ALB placement"
  value       = module.vpc.public_subnets
}

output "private_subnet_ids" {
  description = "List of private subnet IDs for EC2 placement"
  value       = module.vpc.private_subnets
}

# EC2 Outputs
output "instance_ids" {
  description = "Map of availability zone to EC2 instance ID"
  value       = { for az, instance in module.nginx_instances : az => instance.id }
}

output "instance_private_ips" {
  description = "Map of availability zone to instance private IP address"
  value       = { for az, instance in module.nginx_instances : az => instance.private_ip }
}

# ALB Outputs
output "alb_dns_name" {
  description = "ALB DNS name for accessing the nginx web service"
  value       = module.alb.dns_name
}

output "alb_zone_id" {
  description = "ALB Route53 zone ID for DNS record creation"
  value       = module.alb.zone_id
}

output "alb_arn" {
  description = "ALB ARN for WAF or monitoring integration"
  value       = module.alb.arn
}

output "target_group_arn" {
  description = "Target group ARN for instance registration"
  value       = module.alb.target_groups["nginx"].arn
}

# Security Group Outputs
output "alb_security_group_id" {
  description = "ALB security group ID"
  value       = module.alb.security_group_id
}

output "ec2_security_group_ids" {
  description = "Map of availability zone to EC2 security group ID"
  value       = { for az, instance in module.nginx_instances : az => instance.security_group_id }
}

# Monitoring Outputs
output "cloudwatch_log_group_vpc_flow_logs" {
  description = "CloudWatch log group name for VPC Flow Logs"
  value       = var.vpc_flow_logs_enabled ? aws_cloudwatch_log_group.vpc_flow_logs[0].name : null
}

output "cloudwatch_log_group_nginx_access" {
  description = "CloudWatch log group name for nginx access logs"
  value       = aws_cloudwatch_log_group.nginx_access.name
}

output "cloudwatch_log_group_nginx_error" {
  description = "CloudWatch log group name for nginx error logs"
  value       = aws_cloudwatch_log_group.nginx_error.name
}

output "sns_topic_arn" {
  description = "SNS topic ARN for CloudWatch alarm notifications"
  value       = aws_sns_topic.alarms.arn
}

# S3 Bucket Output
output "alb_logs_bucket_name" {
  description = "S3 bucket name for ALB access logs"
  value       = var.alb_access_logs_enabled ? aws_s3_bucket.alb_logs[0].id : null
}
