# ==============================================================================
# EC2 Instance with Nginx and Application Load Balancer
# ==============================================================================
# Feature: 001-ec2-nginx-alb
# Description: Deploy nginx web server behind ALB in ap-southeast-2
# Requirements: FR-001 through FR-012, SC-001 through SC-007
# ==============================================================================

# ------------------------------------------------------------------------------
# Phase 2: Foundational Infrastructure
# ------------------------------------------------------------------------------
# T010: KMS key for EBS encryption
# T011: KMS key for S3 encryption
# T012: S3 bucket for ALB access logs
# T013-T017: IAM role and policies for EC2 instances
# ------------------------------------------------------------------------------

# KMS Key for EBS Volume Encryption (T010)
# Implements FR-009 security requirements with encryption at rest
resource "aws_kms_key" "ebs" {
  description             = "KMS key for EBS volume encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-ebs-key"
    }
  )
}

resource "aws_kms_alias" "ebs" {
  name          = "alias/${var.project_name}-ebs"
  target_key_id = aws_kms_key.ebs.key_id
}

# KMS Key for S3 Bucket Encryption (T011)
# Implements security best practices for S3 data at rest
resource "aws_kms_key" "s3" {
  description             = "KMS key for S3 bucket encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-s3-key"
    }
  )
}

resource "aws_kms_alias" "s3" {
  name          = "alias/${var.project_name}-s3"
  target_key_id = aws_kms_key.s3.key_id
}

# S3 Bucket for ALB Access Logs (T012)
# Implements logging requirements with encryption and lifecycle management
resource "aws_s3_bucket" "alb_logs" {
  count = var.alb_access_logs_enabled ? 1 : 0

  bucket = "${var.project_name}-alb-logs-${data.aws_caller_identity.current.account_id}"

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-alb-logs"
    }
  )
}

resource "aws_s3_bucket_server_side_encryption_configuration" "alb_logs" {
  count = var.alb_access_logs_enabled ? 1 : 0

  bucket = aws_s3_bucket.alb_logs[0].id

  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = aws_kms_key.s3.arn
      sse_algorithm     = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "alb_logs" {
  count = var.alb_access_logs_enabled ? 1 : 0

  bucket = aws_s3_bucket.alb_logs[0].id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "alb_logs" {
  count = var.alb_access_logs_enabled ? 1 : 0

  bucket = aws_s3_bucket.alb_logs[0].id

  rule {
    id     = "expire-old-logs"
    status = "Enabled"

    expiration {
      days = 90
    }

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }
  }
}

# S3 Bucket Policy for ALB Access Logs
resource "aws_s3_bucket_policy" "alb_logs" {
  count = var.alb_access_logs_enabled ? 1 : 0

  bucket = aws_s3_bucket.alb_logs[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSLogDeliveryWrite"
        Effect = "Allow"
        Principal = {
          Service = "elasticloadbalancing.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.alb_logs[0].arn}/*"
      },
      {
        Sid    = "AWSLogDeliveryAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "elasticloadbalancing.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.alb_logs[0].arn
      }
    ]
  })
}

# Data source for AWS account ID
data "aws_caller_identity" "current" {}

# Data source for latest Amazon Linux 2023 AMI
data "aws_ssm_parameter" "amazon_linux_2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

# IAM Policy for Systems Manager Session Manager (T013)
# Enables secure shell access without SSH keys
resource "aws_iam_policy" "ssm_session_manager" {
  name        = "${var.project_name}-ssm-session-manager"
  description = "Allows EC2 instances to connect to Systems Manager Session Manager"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:UpdateInstanceInformation",
          "ssmmessages:CreateControlChannel",
          "ssmmessages:CreateDataChannel",
          "ssmmessages:OpenControlChannel",
          "ssmmessages:OpenDataChannel"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetEncryptionConfiguration"
        ]
        Resource = "*"
      }
    ]
  })

  tags = local.common_tags
}

# IAM Policy for CloudWatch Logs (T014)
# Enables application log shipping to CloudWatch
resource "aws_iam_policy" "cloudwatch_logs" {
  name        = "${var.project_name}-cloudwatch-logs"
  description = "Allows EC2 instances to write logs to CloudWatch"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams"
        ]
        Resource = "arn:aws:logs:ap-southeast-2:${data.aws_caller_identity.current.account_id}:log-group:/aws/ec2/*"
      },
      {
        Effect = "Allow"
        Action = [
          "cloudwatch:PutMetricData"
        ]
        Resource = "*"
      }
    ]
  })

  tags = local.common_tags
}

# IAM Role for EC2 Instances (T015)
# Trust policy restricts role assumption to EC2 service
resource "aws_iam_role" "ec2_instance" {
  name        = "${var.project_name}-ec2-instance-role"
  description = "IAM role for nginx EC2 instances"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      }
    ]
  })

  tags = local.common_tags
}

# Attach IAM Policies to EC2 Role (T016)
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ec2_instance.name
  policy_arn = aws_iam_policy.ssm_session_manager.arn
}

resource "aws_iam_role_policy_attachment" "cloudwatch" {
  role       = aws_iam_role.ec2_instance.name
  policy_arn = aws_iam_policy.cloudwatch_logs.arn
}

# IAM Instance Profile for EC2 (T017)
# Attaches IAM role to EC2 instances
resource "aws_iam_instance_profile" "ec2_instance" {
  name = "${var.project_name}-ec2-instance-profile"
  role = aws_iam_role.ec2_instance.name

  tags = local.common_tags
}

# ------------------------------------------------------------------------------
# Phase 3: User Story 1 - Web Server Infrastructure
# ------------------------------------------------------------------------------
# T019-T023: VPC with multi-AZ public/private subnets
# T024-T030: EC2 instances with nginx
# T031-T039: Application Load Balancer with target group
# T040-T044: Configuration and outputs
# ------------------------------------------------------------------------------

# VPC Module (T019-T023)
# Implements FR-010: VPC with public/private subnets across multiple AZs
# Using hashi-demos-apj/vpc/aws private module
module "vpc" {
  source  = "app.terraform.io/hashi-demos-apj/vpc/aws"
  version = "6.5.0"

  name = "${var.project_name}-vpc"
  cidr = var.vpc_cidr

  azs             = local.azs
  private_subnets = [for i in range(3) : cidrsubnet(var.vpc_cidr, 8, i + 11)] # 10.0.11.0/24, 10.0.12.0/24, 10.0.13.0/24
  public_subnets  = [for i in range(3) : cidrsubnet(var.vpc_cidr, 8, i + 1)]  # 10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24

  enable_nat_gateway     = true
  one_nat_gateway_per_az = true
  enable_dns_hostnames   = true
  enable_dns_support     = true

  tags = local.common_tags
}

# CloudWatch Log Group for VPC Flow Logs
resource "aws_cloudwatch_log_group" "vpc_flow_logs" {
  count = var.vpc_flow_logs_enabled ? 1 : 0

  name              = "/aws/vpc/${var.project_name}"
  retention_in_days = 30

  tags = local.common_tags
}

# VPC Flow Logs
resource "aws_flow_log" "vpc" {
  count = var.vpc_flow_logs_enabled ? 1 : 0

  iam_role_arn    = aws_iam_role.vpc_flow_logs[0].arn
  log_destination = aws_cloudwatch_log_group.vpc_flow_logs[0].arn
  traffic_type    = "ALL"
  vpc_id          = module.vpc.vpc_id

  tags = local.common_tags
}

# IAM Role for VPC Flow Logs
resource "aws_iam_role" "vpc_flow_logs" {
  count = var.vpc_flow_logs_enabled ? 1 : 0

  name = "${var.project_name}-vpc-flow-logs-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "vpc-flow-logs.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy" "vpc_flow_logs" {
  count = var.vpc_flow_logs_enabled ? 1 : 0

  name = "${var.project_name}-vpc-flow-logs-policy"
  role = aws_iam_role.vpc_flow_logs[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams"
        ]
        Resource = "*"
      }
    ]
  })
}

# EC2 Security Group (T024)
# Implements FR-008: Allow traffic from ALB to EC2 on port 80
resource "aws_security_group" "ec2_instances" {
  name        = "${var.project_name}-ec2-instances"
  description = "Security group for nginx EC2 instances"
  vpc_id      = module.vpc.vpc_id

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-ec2-instances"
    }
  )
}

# HTTP ingress from ALB security group only (T029)
resource "aws_vpc_security_group_ingress_rule" "ec2_http_from_alb" {
  security_group_id = aws_security_group.ec2_instances.id

  description                  = "Allow HTTP from ALB"
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.alb.id

  tags = {
    Name = "http-from-alb"
  }
}

# Egress rules for EC2 instances (T030)
resource "aws_vpc_security_group_egress_rule" "ec2_https" {
  security_group_id = aws_security_group.ec2_instances.id

  description = "Allow HTTPS for package updates"
  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"
  cidr_ipv4   = "0.0.0.0/0"

  tags = {
    Name = "https-egress"
  }
}

resource "aws_vpc_security_group_egress_rule" "ec2_http" {
  security_group_id = aws_security_group.ec2_instances.id

  description = "Allow HTTP for package updates"
  from_port   = 80
  to_port     = 80
  ip_protocol = "tcp"
  cidr_ipv4   = "0.0.0.0/0"

  tags = {
    Name = "http-egress"
  }
}

resource "aws_vpc_security_group_egress_rule" "ec2_dns_tcp" {
  security_group_id = aws_security_group.ec2_instances.id

  description = "Allow DNS TCP"
  from_port   = 53
  to_port     = 53
  ip_protocol = "tcp"
  cidr_ipv4   = "0.0.0.0/0"

  tags = {
    Name = "dns-tcp-egress"
  }
}

resource "aws_vpc_security_group_egress_rule" "ec2_dns_udp" {
  security_group_id = aws_security_group.ec2_instances.id

  description = "Allow DNS UDP"
  from_port   = 53
  to_port     = 53
  ip_protocol = "udp"
  cidr_ipv4   = "0.0.0.0/0"

  tags = {
    Name = "dns-udp-egress"
  }
}

resource "aws_vpc_security_group_egress_rule" "ec2_ntp" {
  security_group_id = aws_security_group.ec2_instances.id

  description = "Allow NTP for time synchronization"
  from_port   = 123
  to_port     = 123
  ip_protocol = "udp"
  cidr_ipv4   = "0.0.0.0/0"

  tags = {
    Name = "ntp-egress"
  }
}

# EC2 Instances Module (T025-T028)
# Implements FR-001, FR-002, FR-003, FR-009, FR-012
# Using hashi-demos-apj/ec2-instance/aws private module
module "nginx_instances" {
  source  = "app.terraform.io/hashi-demos-apj/ec2-instance/aws"
  version = "6.1.4"

  for_each = toset(slice(local.azs, 0, var.instance_count))

  name          = "${var.project_name}-${each.key}"
  ami           = data.aws_ssm_parameter.amazon_linux_2023.value
  instance_type = var.instance_type
  subnet_id     = module.vpc.private_subnets[local.az_index[each.key]]

  # User data for nginx installation (T026, T018)
  user_data = base64encode(templatefile("${path.module}/user-data.sh", {
    project_name = var.project_name
    environment  = var.environment
  }))

  # Security
  vpc_security_group_ids      = [aws_security_group.ec2_instances.id]
  associate_public_ip_address = false

  # IAM role (T028)
  create_iam_instance_profile = false
  iam_instance_profile        = aws_iam_instance_profile.ec2_instance.name

  # EBS encryption (T027)
  enable_volume_tags = true
  root_block_device = {
    volume_type           = "gp3"
    volume_size           = 20
    encrypted             = true
    kms_key_id            = aws_kms_key.ebs.arn
    delete_on_termination = true
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-${each.key}"
    }
  )
}

# ALB Security Group (T031)
# Implements FR-007: Allow HTTP/HTTPS from internet
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb"
  description = "Security group for Application Load Balancer"
  vpc_id      = module.vpc.vpc_id

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-alb"
    }
  )
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id

  description = "Allow HTTP from internet"
  from_port   = 80
  to_port     = 80
  ip_protocol = "tcp"
  cidr_ipv4   = "0.0.0.0/0"

  tags = {
    Name = "http-from-internet"
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id

  description = "Allow HTTPS from internet"
  from_port   = 443
  to_port     = 443
  ip_protocol = "tcp"
  cidr_ipv4   = "0.0.0.0/0"

  tags = {
    Name = "https-from-internet"
  }
}

# Egress to EC2 instances only (T032)
resource "aws_vpc_security_group_egress_rule" "alb_to_ec2" {
  security_group_id = aws_security_group.alb.id

  description                  = "Allow HTTP to EC2 instances"
  from_port                    = 80
  to_port                      = 80
  ip_protocol                  = "tcp"
  referenced_security_group_id = aws_security_group.ec2_instances.id

  tags = {
    Name = "http-to-ec2"
  }
}

# Application Load Balancer Module (T033-T038)
# Implements FR-004, FR-005, FR-006, FR-011
# Using hashi-demos-apj/alb/aws private module
module "alb" {
  source  = "app.terraform.io/hashi-demos-apj/alb/aws"
  version = "10.1.0"

  name    = "${var.project_name}-alb"
  vpc_id  = module.vpc.vpc_id
  subnets = module.vpc.public_subnets

  # Load balancer configuration
  load_balancer_type         = "application"
  internal                   = false
  enable_deletion_protection = var.enable_deletion_protection

  # Security
  create_security_group = false
  security_groups       = [aws_security_group.alb.id]

  # Access logs (T038)
  access_logs = var.alb_access_logs_enabled ? {
    enabled = true
    bucket  = aws_s3_bucket.alb_logs[0].id
    prefix  = "alb"
  } : {}

  # HTTP Listener (T035)
  # Implements FR-005: ALB listens on port 80 and forwards to target group
  listeners = {
    http = {
      port     = 80
      protocol = "HTTP"

      forward = {
        target_group_key = "nginx"
      }
    }
  }

  # Target Group Configuration (T036, T037)
  # Implements FR-006: Target group with health checks
  target_groups = {
    nginx = {
      name                              = "${var.project_name}-nginx"
      protocol                          = "HTTP"
      port                              = 80
      target_type                       = "instance"
      deregistration_delay              = 30
      load_balancing_algorithm_type     = "round_robin"
      load_balancing_cross_zone_enabled = true

      # Health check configuration (T037)
      health_check = {
        enabled             = true
        path                = "/"
        protocol            = "HTTP"
        port                = "traffic-port"
        healthy_threshold   = 2
        unhealthy_threshold = 2
        timeout             = 5
        interval            = 30
        matcher             = "200"
      }

      create_attachment = false
    }
  }

  tags = local.common_tags
}

# Target Group Attachments (T039)
# Register EC2 instances with target group
resource "aws_lb_target_group_attachment" "nginx" {
  for_each = module.nginx_instances

  target_group_arn = module.alb.target_groups["nginx"].arn
  target_id        = each.value.id
  port             = 80
}

# ------------------------------------------------------------------------------
# Phase 5: User Story 3 - Monitoring Infrastructure
# ------------------------------------------------------------------------------
# T052-T063: CloudWatch logs, metrics, and alarms
# ------------------------------------------------------------------------------

# CloudWatch Log Groups for Application Logs (T054, T055)
resource "aws_cloudwatch_log_group" "nginx_access" {
  name              = "/aws/ec2/nginx/access"
  retention_in_days = 30

  tags = local.common_tags
}

resource "aws_cloudwatch_log_group" "nginx_error" {
  name              = "/aws/ec2/nginx/error"
  retention_in_days = 30

  tags = local.common_tags
}

# ------------------------------------------------------------------------------
# Phase 4: User Story 2 - High Availability Monitoring
# ------------------------------------------------------------------------------
# T045-T048: CloudWatch alarms for HA validation
# ------------------------------------------------------------------------------

# SNS Topic for Alarm Notifications (T047)
resource "aws_sns_topic" "alarms" {
  name = "${var.project_name}-alarms"

  tags = local.common_tags
}

# CloudWatch Alarm for Unhealthy Targets (T045)
# Implements US2: Detect unhealthy instances for HA validation
resource "aws_cloudwatch_metric_alarm" "unhealthy_targets" {
  alarm_name          = "${var.project_name}-unhealthy-targets"
  alarm_description   = "Alert when any targets are unhealthy"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Average"
  threshold           = 0
  treat_missing_data  = "notBreaching"

  dimensions = {
    TargetGroup  = module.alb.target_groups["nginx"].arn_suffix
    LoadBalancer = module.alb.arn_suffix
  }

  alarm_actions = [aws_sns_topic.alarms.arn]
  ok_actions    = [aws_sns_topic.alarms.arn]

  tags = local.common_tags
}

# CloudWatch Alarm for ALB 5xx Errors (T046)
resource "aws_cloudwatch_metric_alarm" "alb_5xx_errors" {
  alarm_name          = "${var.project_name}-alb-5xx-errors"
  alarm_description   = "Alert when ALB returns 5xx errors"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "HTTPCode_Target_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Sum"
  threshold           = 10
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = module.alb.arn_suffix
  }

  alarm_actions = [aws_sns_topic.alarms.arn]
  ok_actions    = [aws_sns_topic.alarms.arn]

  tags = local.common_tags
}

# CloudWatch Alarm for High CPU Utilization (T056)
# Implements US3: Monitor EC2 instance health
resource "aws_cloudwatch_metric_alarm" "ec2_high_cpu" {
  for_each = module.nginx_instances

  alarm_name          = "${var.project_name}-${each.key}-high-cpu"
  alarm_description   = "Alert when EC2 instance CPU exceeds 80%"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = each.value.id
  }

  alarm_actions = [aws_sns_topic.alarms.arn]
  ok_actions    = [aws_sns_topic.alarms.arn]

  tags = local.common_tags
}

# CloudWatch Alarm for EC2 Status Check Failures (T057)
resource "aws_cloudwatch_metric_alarm" "ec2_status_check" {
  for_each = module.nginx_instances

  alarm_name          = "${var.project_name}-${each.key}-status-check"
  alarm_description   = "Alert when EC2 instance fails status checks"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "StatusCheckFailed"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Maximum"
  threshold           = 0
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = each.value.id
  }

  alarm_actions = [aws_sns_topic.alarms.arn]
  ok_actions    = [aws_sns_topic.alarms.arn]

  tags = local.common_tags
}
