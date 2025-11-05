# Implementation Plan: EC2 Nginx with Application Load Balancer

**Branch**: `001-ec2-nginx-alb` | **Date**: 2025-11-05 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/workspace/specs/001-ec2-nginx-alb/spec.md`

## Summary

Deploy EC2 instances running nginx web server behind an Application Load Balancer in AWS ap-southeast-2 region. Infrastructure will be provisioned across 3 availability zones using private module registry modules for VPC, EC2, and ALB resources. Implementation prioritizes security with private subnet placement, security group referencing, HTTPS encryption, and comprehensive logging.

**Key Technical Approach**:
- **VPC**: Multi-AZ VPC with public/private subnets using `hashi-demos-apj/vpc/aws` module
- **Compute**: Multiple EC2 instances with user data bootstrap for nginx using `hashi-demos-apj/ec2-instance/aws` module
- **Load Balancing**: Application Load Balancer with target group and health checks using `hashi-demos-apj/alb/aws` module
- **High Availability**: Manual multi-instance deployment across 3 AZs (no ASG module available)
- **Security**: HTTPS with TLS 1.3, private subnets, security group referencing, IAM roles, encryption at rest

## Technical Context

**Cloud Provider**: AWS
**Region**: ap-southeast-2 (Sydney, Australia)
**Target Platform**: Linux (Amazon Linux 2023)
**Infrastructure as Code**: Terraform >= 1.8
**Primary Dependencies**:
  - hashi-demos-apj/vpc/aws v6.5.0
  - hashi-demos-apj/ec2-instance/aws v6.1.4
  - hashi-demos-apj/alb/aws v10.1.0
**Storage**: EBS gp3 volumes (20 GB, encrypted with KMS CMK)
**Testing**: Terraform validate, plan, apply in ephemeral HCP Terraform workspace
**Performance Goals**: <5 second response time, support for 1000+ concurrent users
**Constraints**:
  - Must use private module registry (app.terraform.io/hashi-demos-apj)
  - No Auto Scaling Group module available
  - HTTP port 80 initially, HTTPS strongly recommended for production
**Scale/Scope**: 3 EC2 instances across 3 availability zones, 1 Application Load Balancer

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

### Initial Check (Before Research)

| Principle | Status | Notes |
|-----------|--------|-------|
| **Module-First Architecture** | ✅ PASS | Will search private registry for VPC, EC2, ALB modules |
| **Specification-Driven Development** | ✅ PASS | Feature spec complete with clear requirements |
| **Security-First Automation** | ⚠️ WARNING | HTTP port 80 specified, should implement HTTPS |
| **HCP Terraform Prerequisites** | ✅ PASS | Organization: hashi-demos-apj, Project: sandbox, Workspace: sandbox_appaaron-agent-test |
| **File Organization** | ✅ PASS | Will follow standard file structure (main.tf, variables.tf, outputs.tf, etc.) |
| **Variable Management** | ✅ PASS | All variables will have descriptions, types, validation |
| **Credential Management** | ✅ PASS | No static credentials, will use workspace variable sets |
| **Security Best Practices** | ⚠️ WARNING | Need to implement HTTPS, encryption, logging |
| **Least Privilege** | ✅ PASS | Will implement minimal IAM roles, security groups |
| **Workspace Management** | ✅ PASS | Will use ephemeral workspace for testing, then sandbox workspace |

**Gate Decision**: ✅ **PROCEED** with research. Address security warnings during implementation.

### Post-Design Check (After Research)

| Principle | Status | Notes |
|-----------|--------|-------|
| **Module-First Architecture** | ✅ PASS | Using hashi-demos-apj/vpc/aws, ec2-instance/aws, alb/aws modules |
| **Specification-Driven Development** | ✅ PASS | All design decisions mapped to spec requirements |
| **Security-First Automation** | ⚠️ ADDRESSED | HTTPS with TLS 1.3 included in design, HTTP redirects to HTTPS |
| **Module Source Requirement** | ✅ PASS | All modules use app.terraform.io/hashi-demos-apj/ prefix |
| **No ASG Module** | ⚠️ MITIGATED | Using manual multi-instance pattern per constitution guidance |
| **Encryption** | ✅ PASS | EBS encryption with CMK, TLS 1.3 in transit |
| **Logging** | ✅ PASS | ALB access logs, VPC Flow Logs, CloudTrail, application logs |
| **IAM Least Privilege** | ✅ PASS | Custom IAM role with specific permissions for SSM, CloudWatch |
| **Security Groups** | ✅ PASS | Security group referencing, no direct 0.0.0.0/0 to EC2 |
| **Testing Requirements** | ✅ PASS | Ephemeral workspace testing planned with sandbox workspace |

**Gate Decision**: ✅ **PROCEED** with implementation. All constitution requirements satisfied.

## Project Structure

### Documentation (this feature)

```text
specs/001-ec2-nginx-alb/
├── plan.md              # This file (/speckit.plan command output)
├── research.md          # Phase 0 output - module discovery and security analysis
├── data-model.md        # Phase 1 output - infrastructure entities and relationships
├── quickstart.md        # Phase 1 output - deployment and usage instructions
├── checklists/
│   └── requirements.md  # Specification quality validation
└── tasks.md             # Phase 2 output (/speckit.tasks command - NOT created by /speckit.plan)
```

### Source Code (repository root)

```text
/workspace/
├── main.tf              # Module instantiations for VPC, EC2, ALB
├── variables.tf         # Input variable declarations
├── outputs.tf           # Output declarations (ALB DNS, instance IDs, etc.)
├── providers.tf         # AWS provider configuration
├── terraform.tf         # Terraform and provider version constraints
├── locals.tf            # Local value computations
├── override.tf          # HCP Terraform cloud backend configuration for testing
├── sandbox.auto.tfvars.example  # Example variables file for users
├── sandbox.auto.tfvars  # Populated variables file for testing
├── .gitignore           # Terraform-specific gitignore
├── .pre-commit-config.yaml  # Pre-commit hooks configuration
└── README.md            # Auto-generated documentation (terraform-docs)
```

**Structure Decision**: Single Terraform project structure with modular composition using private registry modules. All infrastructure defined in root directory with clear file separation by concern. No subdirectories needed for this scope.

## Complexity Tracking

> **No constitution violations requiring justification**

All design decisions comply with organization constitution:
- ✅ Module-first architecture with private registry modules
- ✅ Security-first automation with HTTPS, encryption, least privilege
- ✅ No hardcoded credentials or static secrets
- ✅ Specification-driven development with clear requirements
- ✅ HCP Terraform workspace management per guidelines
- ✅ Proper file organization and naming conventions

## Phase 0: Research (COMPLETED)

**Deliverable**: `research.md` with module discovery results and security analysis

**Key Findings**:
1. **VPC Module**: `hashi-demos-apj/vpc/aws` v6.5.0 - fully supports multi-AZ, public/private subnets
2. **EC2 Module**: `hashi-demos-apj/ec2-instance/aws` v6.1.4 - supports user data, security groups, IAM roles
3. **ALB Module**: `hashi-demos-apj/alb/aws` v10.1.0 - supports HTTP/HTTPS listeners, target groups, health checks
4. **Missing**: No Auto Scaling Group module in private registry - will use manual multi-instance pattern
5. **Security**: HTTPS with TLS 1.3 is CRITICAL, HTTP-only presents significant risks

**Research Complete**: ✅ All technical unknowns resolved, module specifications retrieved

## Phase 1: Design & Architecture

### 1.1 Network Architecture

**VPC Configuration**:
- **CIDR Block**: 10.0.0.0/16
- **Availability Zones**: ap-southeast-2a, ap-southeast-2b, ap-southeast-2c
- **Public Subnets** (ALB): 10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24
- **Private Subnets** (EC2): 10.0.11.0/24, 10.0.12.0/24, 10.0.13.0/24
- **Internet Gateway**: For public subnet internet access
- **NAT Gateways**: One per AZ (high availability) - 3 total
- **DNS**: Hostnames and support enabled

**Routing**:
- Public subnets: 0.0.0.0/0 → Internet Gateway
- Private subnets: 0.0.0.0/0 → NAT Gateway (in same AZ)
- VPC local: 10.0.0.0/16 → local

**Module**: `hashi-demos-apj/vpc/aws` v6.5.0

```hcl
module "vpc" {
  source  = "app.terraform.io/hashi-demos-apj/vpc/aws"
  version = "6.5.0"

  name = "nginx-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["ap-southeast-2a", "ap-southeast-2b", "ap-southeast-2c"]
  private_subnets = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]

  enable_nat_gateway     = true
  one_nat_gateway_per_az = true
  enable_dns_hostnames   = true
  enable_dns_support     = true
}
```

### 1.2 Compute Architecture

**EC2 Instance Configuration**:
- **Count**: 3 instances (one per AZ for HA)
- **Instance Type**: t3.small (2 vCPU, 2 GB RAM)
- **AMI**: Amazon Linux 2023 (via SSM parameter)
- **Placement**: Private subnets (no public IPs)
- **User Data**: Bootstrap script to install and start nginx
- **Storage**: 20 GB gp3 EBS volume, encrypted with KMS CMK
- **IAM Role**: Systems Manager Session Manager + CloudWatch Logs
- **Security Group**: Allow HTTP (80) from ALB security group only

**Module**: `hashi-demos-apj/ec2-instance/aws` v6.1.4

```hcl
module "nginx_instances" {
  source  = "app.terraform.io/hashi-demos-apj/ec2-instance/aws"
  version = "6.1.4"

  for_each = toset(["ap-southeast-2a", "ap-southeast-2b", "ap-southeast-2c"])

  name          = "nginx-${each.key}"
  instance_type = var.instance_type
  subnet_id     = module.vpc.private_subnets[index(local.azs, each.key)]

  user_data = base64encode(templatefile("${path.module}/user-data.sh", {}))

  create_security_group = true
  security_group_name   = "nginx-instances-${each.key}"
  vpc_id                = module.vpc.vpc_id

  security_group_ingress_rules = {
    http_from_alb = {
      from_port                    = 80
      to_port                      = 80
      protocol                     = "tcp"
      referenced_security_group_id = module.alb.security_group_id
    }
  }

  create_iam_instance_profile = true
  iam_role_policies = {
    ssm_core      = aws_iam_policy.ssm_session_manager.arn
    cloudwatch    = aws_iam_policy.cloudwatch_logs.arn
  }

  root_block_device = {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    kms_key_id            = aws_kms_key.ebs.arn
    delete_on_termination = true
  }
}
```

### 1.3 Load Balancer Architecture

**ALB Configuration**:
- **Type**: Application Load Balancer (Layer 7)
- **Scheme**: Internet-facing
- **Placement**: Public subnets across 3 AZs
- **Listeners**:
  - Port 443 (HTTPS): Forward to nginx target group (TLS 1.3)
  - Port 80 (HTTP): Redirect to HTTPS (301 permanent redirect)
- **Security Group**: Allow HTTP/HTTPS from internet (0.0.0.0/0)
- **Access Logs**: Enabled to S3 bucket
- **Cross-Zone Load Balancing**: Enabled

**Target Group Configuration**:
- **Protocol**: HTTP (ALB to EC2)
- **Port**: 80
- **Target Type**: instance
- **Health Check**:
  - Path: /
  - Interval: 30 seconds
  - Timeout: 5 seconds
  - Healthy threshold: 2
  - Unhealthy threshold: 2
  - Matcher: 200
- **Deregistration Delay**: 30 seconds

**Module**: `hashi-demos-apj/alb/aws` v10.1.0

```hcl
module "alb" {
  source  = "app.terraform.io/hashi-demos-apj/alb/aws"
  version = "10.1.0"

  name    = "nginx-alb"
  vpc_id  = module.vpc.vpc_id
  subnets = module.vpc.public_subnets

  load_balancer_type = "application"
  internal           = false

  create_security_group = true
  security_group_ingress_rules = {
    https = {
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
      description = "HTTPS from internet"
    }
    http = {
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_ipv4   = "0.0.0.0/0"
      description = "HTTP from internet (redirects to HTTPS)"
    }
  }

  security_group_egress_rules = {
    to_instances = {
      from_port                    = 80
      to_port                      = 80
      protocol                     = "tcp"
      referenced_security_group_id = module.nginx_instances["ap-southeast-2a"].security_group_id
      description                  = "HTTP to nginx instances"
    }
  }

  listeners = {
    https = {
      port            = 443
      protocol        = "HTTPS"
      ssl_policy      = "ELBSecurityPolicy-TLS13-1-2-2021-06"
      certificate_arn = aws_acm_certificate.main.arn
      forward = {
        target_group_key = "nginx"
      }
    }
    http_redirect = {
      port     = 80
      protocol = "HTTP"
      redirect = {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
  }

  target_groups = {
    nginx = {
      protocol                      = "HTTP"
      port                          = 80
      target_type                   = "instance"
      deregistration_delay          = 30
      load_balancing_algorithm_type = "round_robin"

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

      create_attachment = false  # Attach instances separately
    }
  }

  access_logs = {
    enabled = true
    bucket  = aws_s3_bucket.alb_logs.id
  }
}
```

### 1.4 Security Architecture

**IAM Roles**:
1. **EC2 Instance Role**:
   - Systems Manager Session Manager (ssm:UpdateInstanceInformation, ssmmessages:*)
   - CloudWatch Logs (logs:CreateLogGroup, logs:PutLogEvents)
   - CloudWatch Metrics (cloudwatch:PutMetricData)
   - EC2 Describe Tags (ec2:DescribeTags)

2. **Trust Policy**: Restrict to EC2 service with account and ARN conditions

**Security Groups**:
1. **ALB Security Group**:
   - Ingress: HTTP (80) and HTTPS (443) from 0.0.0.0/0
   - Egress: HTTP (80) to EC2 security group (security group referencing)

2. **EC2 Security Group**:
   - Ingress: HTTP (80) from ALB security group (security group referencing)
   - Egress: HTTPS (443), HTTP (80), DNS (53), NTP (123) for updates
   - NO SSH (22) - use Systems Manager Session Manager

**Encryption**:
1. **Data in Transit**:
   - TLS 1.3 at ALB (port 443)
   - Security policy: ELBSecurityPolicy-TLS13-1-2-2021-06
   - ACM certificate for domain
   - HTTP redirects to HTTPS

2. **Data at Rest**:
   - EBS volumes encrypted with KMS customer-managed key (CMK)
   - Automatic key rotation enabled
   - S3 buckets encrypted (logs) with KMS CMK

**Logging & Monitoring**:
1. **ALB Access Logs**: S3 bucket (90-day retention)
2. **VPC Flow Logs**: CloudWatch Logs (30-day retention)
3. **CloudTrail**: Multi-region trail for API activity
4. **Application Logs**: Nginx logs to CloudWatch Logs
5. **CloudWatch Alarms**: 5xx errors, unhealthy targets, high CPU

### 1.5 High Availability Strategy

**Multi-AZ Deployment**:
- 3 EC2 instances across 3 availability zones (ap-southeast-2a, 2b, 2c)
- 3 NAT Gateways (one per AZ) for independent outbound connectivity
- ALB automatically distributes traffic across all healthy instances
- Cross-zone load balancing enabled

**Failure Scenarios**:
1. **Single Instance Failure**: ALB health checks detect unhealthy instance (30 seconds), remove from rotation, traffic routes to 2 remaining instances
2. **Availability Zone Failure**: Traffic automatically routes to instances in remaining 2 AZs, no manual intervention
3. **Instance Updates**: Rolling updates by terminating and recreating instances one at a time

**Limitations**:
- No Auto Scaling Group: Cannot automatically scale based on metrics
- Manual scaling: Requires Terraform apply to add/remove instances
- Fixed capacity: 3 instances regardless of load

### 1.6 Monitoring & Observability

**CloudWatch Metrics**:
- **ALB**: Request count, target response time, HTTP 4xx/5xx errors, healthy/unhealthy host count
- **EC2**: CPU utilization, network in/out, disk I/O, status checks
- **Target Group**: Request count per target, target response time

**CloudWatch Alarms**:
1. **alb-high-5xx-errors**: Threshold 10 errors in 10 minutes
2. **alb-unhealthy-targets**: Any unhealthy target triggers alert
3. **nginx-high-cpu**: CPU > 80% for 10 minutes
4. **nginx-status-check-failed**: Instance status check failure

**CloudWatch Dashboards**:
- ALB performance metrics
- EC2 instance health and performance
- Request rates and error rates
- Target group health status

**Log Aggregation**:
- ALB access logs: S3 bucket with lifecycle policy (90 days)
- VPC Flow Logs: CloudWatch Logs (30 days)
- Application logs: CloudWatch Logs (/aws/ec2/nginx/access, /aws/ec2/nginx/error)
- CloudTrail: API activity logs (1 year retention)

## Phase 2: Contracts & Interfaces

### 2.1 Module Inputs (Variables)

**Required Variables**:
- `environment` (string): Deployment environment (dev, staging, prod)
- `vpc_cidr` (string): VPC CIDR block (default: "10.0.0.0/16")
- `availability_zones` (list(string)): AZs to deploy to (default: ["ap-southeast-2a", "ap-southeast-2b", "ap-southeast-2c"])
- `instance_type` (string): EC2 instance type (default: "t3.small")
- `domain_name` (string): Domain name for ACM certificate (e.g., "app.example.com")

**Optional Variables**:
- `project_name` (string): Project name for resource naming (default: "nginx-alb")
- `enable_https` (bool): Enable HTTPS listener (default: true)
- `enable_waf` (bool): Enable AWS WAF (default: false)
- `enable_deletion_protection` (bool): ALB deletion protection (default: true)
- `alb_access_logs_enabled` (bool): Enable ALB access logs (default: true)
- `vpc_flow_logs_enabled` (bool): Enable VPC Flow Logs (default: true)

### 2.2 Module Outputs

**Primary Outputs**:
- `alb_dns_name` (string): ALB DNS name for accessing the application
- `alb_zone_id` (string): ALB Route53 zone ID for DNS records
- `alb_arn` (string): ALB ARN for WAF or monitoring integration
- `vpc_id` (string): VPC identifier
- `private_subnet_ids` (list(string)): Private subnet IDs
- `instance_ids` (list(string)): EC2 instance IDs for all nginx instances
- `instance_private_ips` (map(string)): Map of AZ to instance private IP
- `security_group_alb_id` (string): ALB security group ID
- `security_group_ec2_id` (string): EC2 security group ID
- `target_group_arn` (string): Target group ARN for instance registration

**Monitoring Outputs**:
- `cloudwatch_log_group_vpc_flow_logs` (string): VPC Flow Logs log group name
- `cloudwatch_log_group_app_logs` (string): Application logs log group name
- `sns_topic_arn` (string): SNS topic ARN for CloudWatch alarms

### 2.3 External Interfaces

**AWS Services Integration**:
1. **Route 53**: Can create DNS record pointing to ALB DNS name
2. **ACM**: Certificate for HTTPS (must be in same region: ap-southeast-2)
3. **WAF**: Can attach Web ACL to ALB ARN
4. **CloudWatch**: Metrics and logs automatically published
5. **Systems Manager**: Session Manager for administrative access (no SSH)

**User Interfaces**:
1. **HTTP/HTTPS Access**: Users access application via ALB DNS name
2. **Administrative Access**: Operators use AWS Systems Manager Session Manager
3. **Monitoring**: Operators view CloudWatch dashboards and receive SNS alerts

## Phase 3: Implementation Plan

### 3.1 File Structure

**Core Terraform Files**:
1. `main.tf`: Module instantiations (VPC, EC2, ALB)
2. `variables.tf`: Input variable declarations with validation
3. `outputs.tf`: Output declarations for downstream consumption
4. `providers.tf`: AWS provider configuration
5. `terraform.tf`: Terraform and provider version constraints
6. `locals.tf`: Local value computations (tags, AZ mapping, etc.)

**Configuration Files**:
1. `override.tf`: HCP Terraform cloud backend for testing
2. `sandbox.auto.tfvars.example`: Example variable values for users
3. `sandbox.auto.tfvars`: Populated variable values for testing

**Supporting Files**:
1. `user-data.sh`: EC2 bootstrap script for nginx installation
2. `.gitignore`: Terraform-specific exclusions
3. `.pre-commit-config.yaml`: Pre-commit hooks (terraform fmt, validate, docs, tflint, tfsec)
4. `README.md`: Auto-generated documentation (terraform-docs)

### 3.2 Implementation Sequence

**Phase 1: Foundation (Core Infrastructure)**
1. Create Terraform configuration files (terraform.tf, providers.tf, variables.tf, outputs.tf, locals.tf)
2. Implement VPC module with public/private subnets, NAT Gateways, Internet Gateway
3. Create KMS keys for EBS and S3 encryption
4. Create S3 buckets for ALB access logs (with encryption and lifecycle policies)
5. Implement IAM roles and policies for EC2 instances
6. Create user data script for nginx installation and configuration

**Phase 2: Compute (EC2 Instances)**
1. Implement EC2 module configuration with for_each for multi-AZ deployment
2. Configure security groups for EC2 instances (ingress from ALB only)
3. Attach IAM instance profiles
4. Configure EBS volume encryption with KMS
5. Test user data script bootstrapping

**Phase 3: Load Balancing (ALB)**
1. Implement ALB module configuration
2. Configure HTTPS listener with ACM certificate
3. Configure HTTP redirect listener
4. Create target group with health check configuration
5. Configure security groups for ALB (ingress from internet, egress to EC2)
6. Enable ALB access logs to S3
7. Attach EC2 instances to target group

**Phase 4: Monitoring & Logging**
1. Enable VPC Flow Logs to CloudWatch
2. Configure CloudWatch Logs for application logs
3. Create CloudWatch alarms (5xx errors, unhealthy targets, high CPU)
4. Create SNS topic for alarm notifications
5. Create CloudWatch dashboard for operational visibility

**Phase 5: Security Hardening**
1. Configure HTTPS with TLS 1.3 and strong cipher suites
2. Implement HTTP to HTTPS redirect
3. Configure nginx security headers (X-Frame-Options, CSP, HSTS, etc.)
4. Enable CloudTrail for API activity logging
5. Optional: Deploy AWS WAF with managed rule sets

**Phase 6: Testing & Validation**
1. Run terraform validate to check syntax
2. Run terraform plan to preview changes
3. Create ephemeral HCP Terraform workspace for testing
4. Configure workspace variables from sandbox.auto.tfvars
5. Run terraform apply in ephemeral workspace
6. Execute functional tests (HTTP access, health checks, multi-AZ resilience)
7. Execute security tests (network segmentation, encryption, IAM permissions)
8. Destroy ephemeral workspace after validation
9. Prepare for sandbox workspace deployment

### 3.3 Pre-commit Hooks

**Configuration** (`.pre-commit-config.yaml`):
```yaml
repos:
  - repo: https://github.com/antonbabenko/pre-commit-terraform
    rev: v1.88.0
    hooks:
      - id: terraform_fmt
      - id: terraform_validate
      - id: terraform_docs
        args:
          - --hook-config=--path-to-file=README.md
          - --hook-config=--add-to-existing-file=true
          - --hook-config=--create-file-if-not-exist=true
      - id: terraform_tflint
        args:
          - --args=--config=__GIT_WORKING_DIR__/.tflint.hcl
      - id: terraform_tfsec
        args:
          - --args=--config-file=__GIT_WORKING_DIR__/.tfsec.yml
```

**Hooks Enabled**:
1. `terraform_fmt`: Auto-format code to HashiCorp style
2. `terraform_validate`: Syntax and configuration validation
3. `terraform_docs`: Auto-generate README documentation
4. `terraform_tflint`: Linting for errors and best practices
5. `terraform_tfsec`: Static security analysis

## Next Steps

1. **Review plan with stakeholders**: Confirm architecture decisions and resource sizing
2. **Resolve open questions**: Domain name for HTTPS certificate, notification email for alarms
3. **Run `/speckit.tasks`**: Generate detailed implementation tasks from this plan
4. **Run `/speckit.implement`**: Generate Terraform code based on approved plan
5. **Test in ephemeral workspace**: Validate configuration before sandbox deployment

**Estimated Effort**:
- Terraform code generation: 4-6 hours
- Testing and validation: 2-3 hours
- Documentation: 1-2 hours
- **Total**: 7-11 hours for initial implementation

**Estimated Monthly Cost**: $325-435/month (includes infrastructure, security, and monitoring)
