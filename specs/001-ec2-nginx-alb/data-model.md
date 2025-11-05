# Data Model: EC2 Nginx with Application Load Balancer

**Feature**: 001-ec2-nginx-alb
**Date**: 2025-11-05

## Overview

This document defines the infrastructure entities and their relationships for the nginx ALB deployment. Unlike application data models, this focuses on AWS infrastructure resources and their dependencies.

## Infrastructure Entities

### VPC (Virtual Private Cloud)

**Description**: Network isolation boundary containing all infrastructure components

**Attributes**:
- ID: Unique AWS resource identifier (vpc-xxx)
- CIDR Block: 10.0.0.0/16
- DNS Hostnames: Enabled
- DNS Support: Enabled
- Region: ap-southeast-2

**Relationships**:
- Contains: 6 subnets (3 public, 3 private)
- Contains: 1 Internet Gateway
- Contains: 3 NAT Gateways
- Contains: Multiple route tables

---

### Subnet

**Description**: Network segment within VPC for resource placement

**Types**:
1. **Public Subnet** (3 instances):
   - Purpose: ALB placement, NAT Gateway placement
   - CIDR: 10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24
   - Route: 0.0.0.0/0 → Internet Gateway
   - Availability Zones: ap-southeast-2a, 2b, 2c

2. **Private Subnet** (3 instances):
   - Purpose: EC2 instance placement
   - CIDR: 10.0.11.0/24, 10.0.12.0/24, 10.0.13.0/24
   - Route: 0.0.0.0/0 → NAT Gateway (same AZ)
   - Availability Zones: ap-southeast-2a, 2b, 2c

**Relationships**:
- Belongs to: 1 VPC
- Contains: 0 or more EC2 instances
- Contains: 0 or more NAT Gateways (public subnets only)
- Associated with: 1 Route Table
- Associated with: 0 or more Security Groups (via instances)

---

### EC2 Instance

**Description**: Virtual compute server running nginx web server

**Attributes**:
- ID: Instance identifier (i-xxx)
- Type: t3.small (2 vCPU, 2 GB RAM)
- AMI: Amazon Linux 2023 (latest from SSM parameter)
- Private IP: Dynamic (from subnet CIDR)
- Public IP: None (private subnet)
- State: running
- User Data: Bootstrap script for nginx installation

**Relationships**:
- Belongs to: 1 Private Subnet
- Belongs to: 1 Availability Zone
- Attached to: 1 Security Group
- Attached to: 1 IAM Instance Profile
- Attached to: 1 EBS Volume (root)
- Registered with: 1 Target Group
- Managed by: Systems Manager Session Manager

**Lifecycle**:
1. Launch: User data installs and starts nginx
2. Running: Serves HTTP traffic on port 80
3. Health Checks: ALB monitors instance health
4. Termination: Gracefully deregisters from target group

---

### Application Load Balancer (ALB)

**Description**: Layer 7 load balancer distributing HTTP/HTTPS traffic to EC2 instances

**Attributes**:
- ID: Load balancer identifier
- DNS Name: Auto-generated AWS DNS (*.elb.ap-southeast-2.amazonaws.com)
- Scheme: internet-facing
- Type: application
- Cross-Zone LB: Enabled
- Deletion Protection: Enabled

**Components**:
1. **Listeners** (2):
   - HTTPS (443): TLS termination → forward to target group
   - HTTP (80): Redirect to HTTPS (301)

2. **Target Group** (1):
   - Name: nginx
   - Protocol: HTTP
   - Port: 80
   - Target Type: instance
   - Health Check: GET / (200 OK)

**Relationships**:
- Deployed in: 3 Public Subnets
- Attached to: 1 Security Group
- Contains: 2 Listeners
- Contains: 1 Target Group
- Forwards to: 3 EC2 Instances (via target group)
- Logs to: S3 Bucket (access logs)

---

### Security Group

**Description**: Stateful firewall rules controlling network access

**Types**:

1. **ALB Security Group**:
   - Ingress:
     - HTTPS (443) from 0.0.0.0/0
     - HTTP (80) from 0.0.0.0/0
   - Egress:
     - HTTP (80) to EC2 Security Group (security group referencing)

2. **EC2 Security Group**:
   - Ingress:
     - HTTP (80) from ALB Security Group (security group referencing)
   - Egress:
     - HTTPS (443) to 0.0.0.0/0 (updates, CloudWatch)
     - HTTP (80) to 0.0.0.0/0 (package repos)
     - DNS (53) to 0.0.0.0/0 (name resolution)
     - NTP (123) to 0.0.0.0/0 (time sync)

**Relationships**:
- Belongs to: 1 VPC
- Attached to: 1 or more Resources (ALB or EC2)
- References: Other Security Groups (security group referencing)

**Key Pattern**: Security group referencing creates trust relationships without managing CIDR blocks

---

### Target Group

**Description**: Logical grouping of instances for ALB traffic distribution

**Attributes**:
- ID: Target group identifier
- Name: nginx
- Protocol: HTTP
- Port: 80
- Target Type: instance
- Deregistration Delay: 30 seconds
- Algorithm: round_robin

**Health Check Configuration**:
- Protocol: HTTP
- Path: /
- Port: traffic-port (80)
- Interval: 30 seconds
- Timeout: 5 seconds
- Healthy Threshold: 2 consecutive successes
- Unhealthy Threshold: 2 consecutive failures
- Matcher: 200 (HTTP status code)

**Relationships**:
- Belongs to: 1 VPC
- Associated with: 1 ALB Listener (forward action)
- Contains: 3 EC2 Instance Registrations
- Performs: Health Checks on registered instances

**State Transitions**:
- Initial: EC2 instance registered as "initial"
- Healthy: After 2 consecutive successful health checks
- Unhealthy: After 2 consecutive failed health checks
- Draining: Deregistration initiated, waiting 30 seconds
- Unused: Deregistered

---

### IAM Instance Profile

**Description**: IAM role attached to EC2 instances for AWS service access

**Attributes**:
- Name: nginx-instance-profile
- Role: nginx-instance-role

**Permissions**:
1. **Systems Manager**:
   - ssm:UpdateInstanceInformation
   - ssmmessages:CreateControlChannel
   - ssmmessages:CreateDataChannel
   - ssmmessages:OpenControlChannel
   - ssmmessages:OpenDataChannel

2. **CloudWatch Logs**:
   - logs:CreateLogGroup
   - logs:CreateLogStream
   - logs:PutLogEvents
   - logs:DescribeLogStreams

3. **CloudWatch Metrics**:
   - cloudwatch:PutMetricData

4. **EC2 Tags**:
   - ec2:DescribeTags

**Relationships**:
- Attached to: 3 EC2 Instances
- Assumes: IAM Role with policies
- Grants: AWS service access without credentials

---

### KMS Key (Customer Managed)

**Description**: Encryption key for data at rest

**Purpose**:
1. EBS Volume Encryption: Encrypts root volumes for all EC2 instances
2. S3 Bucket Encryption: Encrypts ALB access logs

**Attributes**:
- Type: Customer Managed Key (CMK)
- Key Rotation: Enabled (annual)
- Deletion Window: 30 days

**Relationships**:
- Encrypts: 3 EBS Volumes (one per instance)
- Encrypts: 1 S3 Bucket (ALB logs)
- Managed by: KMS service
- Accessed by: EC2 service (for EBS) and ALB service (for S3)

---

### S3 Bucket

**Description**: Object storage for ALB access logs

**Attributes**:
- Name: alb-logs-{account-id}-{region}
- Region: ap-southeast-2
- Encryption: KMS CMK
- Versioning: Disabled
- Public Access: Blocked (all 4 settings)

**Lifecycle Policy**:
- Transition to Standard-IA: 30 days
- Expire: 90 days

**Relationships**:
- Receives: ALB access logs
- Encrypted by: KMS Key
- Managed by: S3 service

---

### CloudWatch Log Group

**Description**: Centralized log storage and management

**Types**:

1. **VPC Flow Logs**:
   - Name: /aws/vpc/flowlogs
   - Retention: 30 days
   - Purpose: Network traffic analysis

2. **Application Logs**:
   - Name: /aws/ec2/nginx/access
   - Retention: 30 days
   - Purpose: Nginx access logs

3. **Error Logs**:
   - Name: /aws/ec2/nginx/error
   - Retention: 30 days
   - Purpose: Nginx error logs

**Relationships**:
- Receives: Log streams from VPC, EC2 instances
- Encrypted by: KMS Key
- Queried by: CloudWatch Logs Insights

---

## Relationships Diagram

```
VPC (10.0.0.0/16)
├── Internet Gateway
├── Public Subnets (3) [10.0.1-3.0/24]
│   ├── Application Load Balancer
│   │   ├── HTTPS Listener (443) → Target Group
│   │   └── HTTP Listener (80) → Redirect to HTTPS
│   └── NAT Gateways (3) [one per AZ]
│
├── Private Subnets (3) [10.0.11-13.0/24]
│   └── EC2 Instances (3) [one per AZ]
│       ├── Nginx (port 80)
│       ├── IAM Instance Profile (SSM, CloudWatch)
│       ├── Security Group (HTTP from ALB)
│       └── EBS Volume (encrypted with KMS)
│
├── Target Group (nginx)
│   ├── Registered: 3 EC2 Instances
│   ├── Health Check: GET / → 200 OK
│   └── Algorithm: round_robin
│
├── Security Groups
│   ├── ALB Security Group
│   │   ├── Ingress: HTTP (80), HTTPS (443) from 0.0.0.0/0
│   │   └── Egress: HTTP (80) to EC2 Security Group
│   └── EC2 Security Group
│       ├── Ingress: HTTP (80) from ALB Security Group
│       └── Egress: HTTPS (443), HTTP (80), DNS (53), NTP (123)
│
└── Monitoring
    ├── CloudWatch Logs (VPC Flow, Application, Errors)
    ├── CloudWatch Metrics (ALB, EC2, Target Group)
    └── CloudWatch Alarms (5xx errors, unhealthy targets, high CPU)
```

---

## Key Patterns and Constraints

### Security Group Referencing

**Pattern**: EC2 instances allow traffic only from ALB security group, not CIDR blocks

**Benefits**:
- Automatic updates as ALB instances scale
- No CIDR management overhead
- Clear trust relationships
- Prevents lateral movement

### Multi-AZ Deployment

**Pattern**: Resources distributed across 3 availability zones for fault tolerance

**Components**:
- 3 Public Subnets (one per AZ)
- 3 Private Subnets (one per AZ)
- 3 NAT Gateways (one per AZ)
- 3 EC2 Instances (one per AZ)
- 1 ALB (spans all 3 AZs automatically)

**Constraints**:
- Minimum 2 AZs required for ALB
- Using 3 AZs for enhanced availability
- NAT Gateways per-AZ for independent outbound connectivity

### Health Check State Machine

**States**:
1. Initial → Healthy (2 consecutive 200 responses in 60 seconds)
2. Healthy → Unhealthy (2 consecutive failures in 60 seconds)
3. Unhealthy → Removed from rotation (traffic stops immediately)
4. Unhealthy → Healthy (2 consecutive 200 responses in 60 seconds)

**Timing**:
- Check Interval: 30 seconds
- Timeout: 5 seconds
- Total detection time: 60 seconds (2 checks × 30 second interval)

---

## Resource Naming Convention

**Pattern**: `{environment}-{resource-type}-{purpose}-{az}`

**Examples**:
- VPC: `nginx-vpc`
- Subnets: `nginx-public-ap-southeast-2a`, `nginx-private-ap-southeast-2b`
- EC2: `nginx-ap-southeast-2a`, `nginx-ap-southeast-2b`, `nginx-ap-southeast-2c`
- ALB: `nginx-alb`
- Target Group: `nginx-tg`
- Security Groups: `nginx-alb-sg`, `nginx-ec2-sg`

**Tags**:
All resources tagged with:
- Environment: sandbox
- Project: nginx-alb
- ManagedBy: terraform
- Repository: appaaron-agent-test

---

## State Management

**Terraform State**: Managed in HCP Terraform workspace

**Workspace**: sandbox_appaaron-agent-test

**State Contents**:
- VPC and networking resources (subnets, IGW, NAT, route tables)
- EC2 instances and related resources (AMI, instance profile, EBS)
- ALB and target group resources
- Security groups and rules
- IAM roles and policies
- KMS keys
- S3 buckets
- CloudWatch log groups and alarms
- SNS topics

**State Locking**: Automatic via HCP Terraform

---

## Dependencies and Ordering

**Creation Order** (Terraform handles automatically via resource references):

1. **Foundation**:
   - VPC
   - Internet Gateway
   - Subnets (public and private)
   - NAT Gateways (requires public subnets)
   - Route Tables

2. **Security**:
   - KMS Keys
   - IAM Roles and Policies
   - S3 Buckets (for logs)

3. **Compute**:
   - Security Groups
   - IAM Instance Profiles
   - EC2 Instances

4. **Load Balancing**:
   - Target Group
   - ALB
   - Listeners
   - Target Attachments (EC2 to Target Group)

5. **Monitoring**:
   - CloudWatch Log Groups
   - CloudWatch Alarms
   - SNS Topics

**Destruction Order**: Automatic reverse of creation order via Terraform dependency graph
