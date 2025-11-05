# Research: EC2 Nginx with Application Load Balancer

**Feature**: 001-ec2-nginx-alb
**Date**: 2025-11-05
**Region**: ap-southeast-2 (Sydney)
**Organization**: hashi-demos-apj

## Executive Summary

This research document consolidates findings from private module registry searches and AWS security best practices analysis for deploying EC2 instances running nginx behind an Application Load Balancer in AWS ap-southeast-2.

**Key Findings:**
- ✅ VPC module available: `hashi-demos-apj/vpc/aws` v6.5.0
- ✅ EC2 module available: `hashi-demos-apj/ec2-instance/aws` v6.1.4
- ✅ ALB module available: `hashi-demos-apj/alb/aws` v10.1.0
- ❌ No Auto Scaling Group module found in private registry
- ⚠️ HTTP-only (port 80) presents critical security risks - HTTPS strongly recommended

---

## 1. Module Discovery Results

### 1.1 VPC Module

**Module ID**: `hashi-demos-apj/vpc/aws`
**Version**: `6.5.0`
**Source**: `app.terraform.io/hashi-demos-apj/vpc/aws`

**Capabilities**:
- ✅ Multi-AZ deployment support
- ✅ Public and private subnet configuration
- ✅ NAT Gateway options (single, per-AZ, per-subnet)
- ✅ Internet Gateway creation
- ✅ VPC Flow Logs support
- ✅ DNS hostname and support configuration

**Key Required Inputs**:
- `name` (string): VPC name identifier
- `cidr` (string): VPC CIDR block (e.g., "10.0.0.0/16")
- `azs` (list(string)): Availability zones list
- `private_subnets` (list(string)): Private subnet CIDR blocks
- `public_subnets` (list(string)): Public subnet CIDR blocks

**Key Optional Inputs**:
- `enable_nat_gateway` (bool, default: false): Enable NAT for private subnets
- `single_nat_gateway` (bool, default: false): Use single NAT (cost-optimized)
- `one_nat_gateway_per_az` (bool, default: false): One NAT per AZ (high availability)
- `enable_dns_hostnames` (bool, default: true): Enable DNS hostnames
- `enable_flow_log` (bool, default: false): Enable VPC Flow Logs

**Key Outputs**:
- `vpc_id`: VPC identifier
- `vpc_cidr_block`: VPC CIDR block
- `private_subnets`: List of private subnet IDs
- `public_subnets`: List of public subnet IDs
- `nat_public_ips`: NAT Gateway public IPs
- `azs`: Availability zones used

**Decision**: Use this module for VPC provisioning with multi-AZ configuration.

### 1.2 EC2 Instance Module

**Module ID**: `hashi-demos-apj/ec2-instance/aws`
**Version**: `6.1.4`
**Source**: `app.terraform.io/hashi-demos-apj/ec2-instance/aws`

**Capabilities**:
- ✅ User data / bootstrap script support
- ✅ Security group creation and management
- ✅ IAM instance profile support
- ✅ EBS volume encryption
- ✅ Detailed monitoring
- ✅ Multiple instance creation via `for_each` or `count`
- ❌ No native Auto Scaling Group support

**Key Inputs**:
- `user_data` (string): Bootstrap script for nginx installation
- `user_data_replace_on_change` (bool): Recreate on user data change
- `subnet_id` (string): VPC subnet for instance placement
- `vpc_security_group_ids` (list): Security group IDs
- `instance_type` (string, default: "t3.micro"): Instance type
- `ami` (string): AMI ID to use
- `ami_ssm_parameter` (string): SSM parameter for AMI (default: Amazon Linux 2023)
- `create_security_group` (bool, default: true): Create security group
- `security_group_ingress_rules` (map): Ingress rule definitions
- `create_iam_instance_profile` (bool): Create IAM instance profile
- `iam_role_policies` (map): Policies to attach to IAM role
- `root_block_device` (object): Root volume configuration
- `monitoring` (bool): Enable detailed monitoring

**Key Outputs**:
- `id`: Instance ID
- `arn`: Instance ARN
- `public_ip`: Public IP address (if assigned)
- `private_ip`: Private IP address
- `private_dns`: Private DNS name
- `security_group_id`: Security group ID (if created)
- `primary_network_interface_id`: Network interface ID

**Decision**: Use this module with `for_each` to create multiple nginx instances across availability zones. Manual high availability pattern instead of Auto Scaling Group.

### 1.3 Application Load Balancer Module

**Module ID**: `hashi-demos-apj/alb/aws`
**Version**: `10.1.0`
**Source**: `app.terraform.io/hashi-demos-apj/alb/aws`

**Capabilities**:
- ✅ Application Load Balancer creation
- ✅ HTTP/HTTPS listener configuration
- ✅ Target group management with health checks
- ✅ Security group creation and management
- ✅ TLS/SSL certificate support (ACM integration)
- ✅ Advanced routing rules
- ✅ Cross-zone load balancing
- ✅ Access logging to S3
- ✅ AWS WAF integration
- ✅ Route53 DNS record creation

**Key Inputs**:
- `name` (string): Load balancer name
- `vpc_id` (string): VPC identifier
- `subnets` (list(string)): Subnet IDs (minimum 2 AZs)
- `load_balancer_type` (string, default: "application"): Type of load balancer
- `internal` (bool, default: false): Internal vs internet-facing
- `create_security_group` (bool, default: true): Create security group
- `security_group_ingress_rules` (map): Ingress rule definitions
- `security_group_egress_rules` (map): Egress rule definitions
- `listeners` (map): Listener configurations (port, protocol, actions)
- `target_groups` (map): Target group configurations
- `access_logs` (object): S3 bucket for access logs
- `enable_deletion_protection` (bool, default: true): Deletion protection
- `enable_cross_zone_load_balancing` (bool, default: true): Cross-zone LB

**Target Group Health Check Configuration**:
- `enabled` (bool): Enable health checks
- `healthy_threshold` (number): Consecutive successful checks
- `unhealthy_threshold` (number): Consecutive failed checks
- `interval` (number): Check interval in seconds
- `path` (string): Health check path (e.g., "/")
- `port` (string): Health check port
- `protocol` (string): Health check protocol (HTTP/HTTPS)
- `timeout` (number): Timeout in seconds
- `matcher` (string): Success response codes (e.g., "200")

**Key Outputs**:
- `id`: Load balancer ID/ARN
- `arn`: Load balancer ARN
- `dns_name`: Load balancer DNS name (primary access endpoint)
- `zone_id`: Route53 zone ID
- `listeners`: Map of created listeners
- `target_groups`: Map of created target groups
- `security_group_id`: Security group ID
- `security_group_arn`: Security group ARN

**Decision**: Use this module for ALB provisioning with HTTP listener and nginx target group configuration.

### 1.4 Missing Modules

**Auto Scaling Group Module**: Not found in private registry (`hashi-demos-apj` organization).

**Impact**: Cannot use module-based Auto Scaling Group for dynamic scaling and self-healing.

**Mitigation Options**:
1. **Manual Multi-Instance Deployment** (Recommended): Use EC2 module with `for_each` to create multiple instances across AZs
2. **Raw ASG Resource**: Create `aws_autoscaling_group` resource directly (violates constitution module-first principle)
3. **Request Module**: Contact platform team to publish ASG module to private registry

**Decision**: Use Option 1 (manual multi-instance) to comply with module-first architecture principle.

---

## 2. Architecture Decisions

### 2.1 High Availability Strategy

**Decision**: Multi-AZ deployment with manual instance management

**Rationale**:
- No Auto Scaling Group module available in private registry
- Constitution mandates module-first approach
- Manual multi-instance deployment provides basic HA
- Can manually scale by adjusting instance count in Terraform

**Implementation**:
```hcl
locals {
  availability_zones = ["ap-southeast-2a", "ap-southeast-2b", "ap-southeast-2c"]
}

module "nginx_instances" {
  source = "app.terraform.io/hashi-demos-apj/ec2-instance/aws"
  version = "6.1.4"

  for_each = toset(local.availability_zones)

  name = "nginx-${each.key}"
  subnet_id = module.vpc.private_subnets[index(local.availability_zones, each.key)]
  # ... additional configuration
}
```

**Alternatives Considered**:
- **Auto Scaling Group with raw resources**: Rejected due to constitution violation
- **Single instance**: Rejected due to availability requirements (FR-009)
- **Public module for ASG**: Requires explicit user approval per constitution

### 2.2 Network Architecture

**Decision**: Three-tier network with public/private subnet separation

**Architecture**:
```
VPC: 10.0.0.0/16
├── Public Subnets (ALB placement)
│   ├── ap-southeast-2a: 10.0.1.0/24
│   ├── ap-southeast-2b: 10.0.2.0/24
│   └── ap-southeast-2c: 10.0.3.0/24
├── Private Subnets (EC2 instances)
│   ├── ap-southeast-2a: 10.0.11.0/24
│   ├── ap-southeast-2b: 10.0.12.0/24
│   └── ap-southeast-2c: 10.0.13.0/24
├── Internet Gateway (public subnet route: 0.0.0.0/0 → igw)
└── NAT Gateways (private subnet route: 0.0.0.0/0 → nat)
    ├── ap-southeast-2a NAT in public subnet 2a
    ├── ap-southeast-2b NAT in public subnet 2b
    └── ap-southeast-2c NAT in public subnet 2c
```

**Rationale**:
- Security best practice: EC2 instances in private subnets without public IPs
- ALB in public subnets to accept internet traffic
- NAT Gateways in each AZ for outbound traffic and HA
- Multi-AZ deployment for fault tolerance

**Alternatives Considered**:
- **Single NAT Gateway**: Lower cost but single point of failure (rejected for HA requirement)
- **EC2 in public subnets**: Direct internet exposure, security risk (rejected per security analysis)
- **2 AZs instead of 3**: Lower redundancy (rejected for production readiness)

### 2.3 Security Group Strategy

**Decision**: Security group referencing for trust relationships

**Configuration**:
1. **ALB Security Group**:
   - Ingress: HTTP (80) from 0.0.0.0/0, HTTPS (443) from 0.0.0.0/0
   - Egress: HTTP (80) to EC2 security group ONLY (no 0.0.0.0/0)

2. **EC2 Security Group**:
   - Ingress: HTTP (80) from ALB security group ONLY (no CIDR blocks)
   - Egress: HTTPS (443), HTTP (80), DNS (53), NTP (123) for updates and time sync
   - NO SSH (port 22) - use AWS Systems Manager Session Manager

**Rationale**:
- Security group referencing creates stateful trust relationships
- Prevents direct access to EC2 instances even from within VPC
- Automatically scales as instances are added/removed
- Follows AWS Well-Architected Security Pillar guidelines

**Alternatives Considered**:
- **CIDR-based rules**: Brittle, doesn't scale with dynamic instances (rejected)
- **Wide open egress (0.0.0.0/0 all ports)**: Data exfiltration risk (rejected)
- **SSH access via bastion**: Additional complexity, key management burden (rejected)

### 2.4 IAM Role Design

**Decision**: Minimal IAM role with Systems Manager and CloudWatch permissions

**Permissions**:
1. **Systems Manager Session Manager**: Administrative access without SSH
2. **CloudWatch Logs**: Write nginx logs to CloudWatch
3. **CloudWatch Metrics**: Publish custom application metrics
4. **EC2 Describe Tags**: Self-discovery for configuration

**Rationale**:
- No SSH keys to manage or rotate
- All administrative sessions logged to CloudWatch
- Supports monitoring and observability requirements
- Follows least privilege principle

**Alternatives Considered**:
- **AWS managed policies (AmazonSSMManagedInstanceCore)**: Too broad (rejected)
- **SSH with EC2 Instance Connect**: Still requires port 22 open (rejected)
- **No IAM role**: Cannot access AWS services or administrative access (rejected)

### 2.5 Encryption Strategy

**Decision**: Encryption at rest and in transit at all tiers

**Implementation**:
1. **In Transit**:
   - **CRITICAL**: Implement HTTPS with TLS 1.3 at ALB (port 443)
   - HTTP listener redirects to HTTPS (301 permanent redirect)
   - TLS policy: `ELBSecurityPolicy-TLS13-1-2-2021-06`
   - Certificate: AWS Certificate Manager (ACM)

2. **At Rest**:
   - EBS volumes encrypted with customer-managed KMS key (CMK)
   - Automatic key rotation enabled
   - S3 buckets encrypted (logs) with KMS CMK

**Rationale**:
- HTTP-only traffic is CRITICAL security risk per security analysis
- Credentials and session data transmitted in cleartext without TLS
- Vulnerable to man-in-the-middle (MITM) attacks
- Compliance requirements typically mandate encryption

**Alternatives Considered**:
- **HTTP-only**: CRITICAL security risk, credentials in cleartext (rejected)
- **AWS managed KMS keys**: Less control over key policy (rejected)
- **No encryption at rest**: Data exposure if volume extracted (rejected)

---

## 3. Security Best Practices Summary

### 3.1 Critical Security Findings

**CRITICAL Issues**:
1. **HTTP-only traffic (port 80)**: Credentials transmitted in cleartext, vulnerable to MITM attacks
2. **No AWS WAF**: No protection against OWASP Top 10 attacks (SQL injection, XSS, etc.)
3. **Missing logging**: No ALB access logs or VPC Flow Logs for security monitoring

**HIGH Priority Issues**:
4. **No CloudWatch alarms**: Incidents and failures go unnoticed
5. **Security group egress unrestricted**: Potential data exfiltration path
6. **No vulnerability scanning**: Unknown CVEs in running instances

### 3.2 Recommended Security Controls

**Network Security**:
- ✅ EC2 instances in private subnets (no public IPs)
- ✅ Security group referencing (not CIDR blocks)
- ✅ Multi-AZ NAT Gateways for HA
- ⚠️ HTTPS/TLS at ALB (CRITICAL - must implement)
- ⚠️ Network ACLs as secondary defense layer (recommended)
- ⚠️ VPC Flow Logs enabled (HIGH priority)

**Access Control**:
- ✅ IAM roles with least privilege
- ✅ Systems Manager Session Manager (no SSH)
- ⚠️ MFA for administrative IAM users (HIGH priority)
- ⚠️ No long-lived credentials or access keys

**Data Protection**:
- ⚠️ TLS 1.3 for data in transit (CRITICAL)
- ⚠️ EBS encryption with CMK (HIGH priority)
- ⚠️ KMS key rotation enabled (HIGH priority)
- ⚠️ S3 bucket encryption for logs (MEDIUM priority)

**Monitoring & Logging**:
- ⚠️ ALB access logs to S3 (CRITICAL)
- ⚠️ VPC Flow Logs to CloudWatch (HIGH priority)
- ⚠️ CloudTrail for API activity (HIGH priority)
- ⚠️ CloudWatch alarms for errors and health (HIGH priority)
- ⚠️ Application logs to CloudWatch (MEDIUM priority)

**Application Security**:
- ⚠️ AWS WAF with managed rule sets (HIGH priority)
- ⚠️ Nginx security headers (X-Frame-Options, CSP, HSTS) (HIGH priority)
- ⚠️ Rate limiting (nginx and WAF) (MEDIUM priority)
- ⚠️ Hide nginx version (server_tokens off) (LOW priority)

**Vulnerability Management**:
- ⚠️ Amazon Inspector for vulnerability scanning (HIGH priority)
- ⚠️ Systems Manager Patch Manager for automated patching (HIGH priority)
- ⚠️ GuardDuty for threat detection (MEDIUM priority)

### 3.3 OWASP Top 10 Mitigations

| OWASP Risk | Mitigation | Implementation |
|------------|------------|----------------|
| A01:2021 - Broken Access Control | IAM roles, Security groups | Least privilege IAM policies, restrictive SGs |
| A02:2021 - Cryptographic Failures | TLS, KMS encryption | TLS 1.3 at ALB, EBS encryption with CMK |
| A03:2021 - Injection | AWS WAF | WAF SQLi rule set, input validation |
| A04:2021 - Insecure Design | Defense in depth | Security groups, NACLs, private subnets |
| A05:2021 - Security Misconfiguration | AWS Config | Config rules, secure baselines, no defaults |
| A06:2021 - Vulnerable Components | Inspector, Patch Manager | Vulnerability scanning, automated patching |
| A07:2021 - Auth Failures | IAM, SSM Session Manager | MFA, temporary credentials, no SSH keys |
| A08:2021 - Software/Data Integrity | AMI verification | Verify package signatures, immutable infra |
| A09:2021 - Logging/Monitoring Failures | CloudWatch, CloudTrail | Comprehensive logging, alerting, retention |
| A10:2021 - SSRF | WAF, IMDSv2 | WAF rules, enforce IMDSv2, egress filtering |

---

## 4. Cost Optimization Considerations

### 4.1 Instance Sizing

**Recommendation**: Start with t3.small instances

**Rationale**:
- Nginx is lightweight (10-20 MB memory footprint)
- t3.micro (2 vCPU, 1 GB RAM) may be insufficient for production traffic
- t3.small (2 vCPU, 2 GB RAM) provides headroom for spikes
- Burstable performance suitable for web server workload
- Can adjust based on CloudWatch metrics after deployment

**Cost Comparison** (ap-southeast-2 pricing):
- t3.micro: ~$0.0132/hour = ~$9.50/month per instance
- t3.small: ~$0.0264/hour = ~$19/month per instance
- t3.medium: ~$0.0528/hour = ~$38/month per instance

### 4.2 NAT Gateway Strategy

**Recommendation**: One NAT Gateway per AZ (high availability)

**Cost Consideration**:
- NAT Gateway: $0.059/hour = ~$43/month per gateway
- Data processing: $0.059/GB
- 3 AZs = ~$129/month for NAT Gateways (fixed cost)

**Alternatives**:
- **Single NAT Gateway**: ~$43/month (saves $86/month) but single point of failure
- **VPC Endpoints**: Reduce NAT Gateway data transfer for AWS services (S3, CloudWatch, SSM)

**VPC Endpoint Cost** (recommended for cost optimization):
- Interface endpoint: $0.012/hour = ~$9/month per endpoint
- S3 gateway endpoint: FREE
- Recommended endpoints: S3 (free), SSM ($9), EC2Messages ($9), SSMMessages ($9), Logs ($9) = $36/month
- Savings: Reduces NAT Gateway data transfer charges

### 4.3 Storage Optimization

**Recommendation**: GP3 EBS volumes with appropriate sizing

**Configuration**:
- Volume type: gp3 (general purpose SSD)
- Size: 20 GB (nginx + OS + logs)
- IOPS: 3000 (default, sufficient for web server)
- Throughput: 125 MB/s (default)

**Cost** (ap-southeast-2):
- gp3: $0.096/GB-month = ~$1.92/month per instance
- 3 instances = ~$5.76/month

### 4.4 Data Transfer Costs

**Considerations**:
- ALB to EC2 (same AZ): FREE
- ALB to EC2 (cross-AZ): $0.01/GB (minimize with proper subnet mapping)
- Internet egress: $0.114/GB (first 10 TB)
- NAT Gateway data processing: $0.059/GB

**Optimization**:
- Place ALB and EC2 instances in corresponding AZs to avoid cross-AZ charges
- Use VPC endpoints to avoid NAT Gateway charges for AWS service traffic

### 4.5 Estimated Monthly Cost

**Base Infrastructure** (3 instances, 3 AZs):
| Component | Cost |
|-----------|------|
| 3x t3.small instances | $57/month |
| Application Load Balancer | $22/month (base) + $0.008/LCU-hour |
| 3x NAT Gateways | $129/month |
| EBS volumes (60 GB total) | $6/month |
| VPC endpoints (4 interface) | $36/month |
| **Subtotal** | **~$250/month** |

**Security & Monitoring** (estimated):
| Component | Cost |
|-----------|------|
| AWS WAF | $5 + ~$20-50/month (rules + requests) |
| VPC Flow Logs | ~$10-30/month |
| CloudWatch Logs | ~$10-20/month |
| GuardDuty | ~$20-40/month |
| KMS keys | ~$5-10/month |
| S3 (logs storage) | ~$5-10/month |
| **Subtotal** | **~$75-185/month** |

**Total Estimated Cost**: $325-435/month

**Cost Optimization Opportunities**:
- Use t3.micro for sandbox/dev: Save ~$19/month per instance
- Single NAT Gateway (non-prod): Save $86/month (but lose HA)
- Reduce to 2 AZs: Save ~$50/month (but lower redundancy)
- Disable GuardDuty in non-prod: Save ~$30/month

---

## 5. Implementation Priorities

### Phase 1: Core Infrastructure (MVP)

**Goal**: Deploy functional nginx behind ALB with basic security

**Components**:
1. VPC with public/private subnets (3 AZs)
2. Internet Gateway and NAT Gateways
3. ALB in public subnets with HTTP listener
4. 3 EC2 instances in private subnets with nginx
5. Security groups (ALB and EC2)
6. Target group with health checks
7. IAM role for EC2 instances

**Deliverable**: Accessible nginx welcome page via ALB DNS name

### Phase 2: Security Hardening

**Goal**: Implement critical security controls

**Components**:
1. HTTPS/TLS at ALB with ACM certificate (CRITICAL)
2. HTTP to HTTPS redirect
3. EBS encryption with KMS CMK
4. Systems Manager Session Manager configuration
5. ALB access logs to S3
6. VPC Flow Logs to CloudWatch
7. CloudTrail enabled

**Deliverable**: Encrypted traffic, secure administrative access, comprehensive logging

### Phase 3: Monitoring & Operations

**Goal**: Enable observability and automated operations

**Components**:
1. CloudWatch alarms (5xx errors, unhealthy targets, CPU)
2. Application logs to CloudWatch
3. CloudWatch dashboard
4. AWS WAF with managed rule sets
5. Systems Manager Patch Manager
6. Amazon Inspector for vulnerability scanning

**Deliverable**: Proactive monitoring, automated patching, security scanning

### Phase 4: Advanced Security (Optional)

**Goal**: Defense in depth and compliance

**Components**:
1. Network ACLs (public and private subnets)
2. VPC endpoints (S3, SSM, CloudWatch, EC2Messages)
3. GuardDuty threat detection
4. AWS Config rules for compliance
5. Security Hub integration
6. Nginx security hardening (headers, rate limiting)

**Deliverable**: Comprehensive security posture, compliance readiness

---

## 6. Testing Strategy

### 6.1 Functional Testing

**HTTP Connectivity**:
- Access ALB DNS name via HTTP and verify nginx welcome page
- Verify HTTP 200 response
- Confirm ALB distributes requests across multiple instances (check logs)

**Health Checks**:
- Verify target group shows all instances as healthy
- Simulate instance failure (stop nginx service) and verify ALB marks as unhealthy
- Confirm ALB stops routing traffic to unhealthy instance

**Multi-AZ Resilience**:
- Terminate instance in one AZ
- Verify traffic continues to flow to remaining instances
- Confirm no user-facing impact

### 6.2 Security Testing

**Network Segmentation**:
- Attempt direct HTTP access to EC2 private IP (should fail - timeout)
- Verify instances have no public IPs assigned
- Confirm all traffic routes through ALB

**IAM Permissions**:
- Test Systems Manager Session Manager access to instances
- Verify IAM role has only required permissions
- Attempt unauthorized actions (should be denied)

**Encryption**:
- Verify EBS volumes show "encrypted" status
- Confirm TLS is enforced at ALB (if HTTPS implemented)
- Test HTTP to HTTPS redirect (if implemented)

### 6.3 Performance Testing

**Load Testing**:
- Use Apache Bench (ab) or wrk to simulate concurrent requests
- Monitor ALB metrics (request count, target response time)
- Monitor EC2 metrics (CPU, network, memory)
- Verify performance meets success criteria (SC-001: <5 second response)

**Scalability Testing**:
- Add/remove instances via Terraform
- Verify ALB automatically includes/excludes targets
- Confirm zero downtime during scaling operations

### 6.4 Operational Testing

**Deployment Validation**:
- Terraform plan succeeds without errors
- Terraform apply completes in <10 minutes (SC-005)
- All resources created in ap-southeast-2 region (SC-006)

**Logging Verification**:
- Confirm ALB access logs appear in S3
- Verify VPC Flow Logs in CloudWatch
- Check application logs reach CloudWatch (if configured)

**Monitoring Validation**:
- Trigger CloudWatch alarms by simulating failures
- Verify SNS notifications are sent
- Confirm metrics are being collected

---

## 7. Rollback and Disaster Recovery

### 7.1 Rollback Strategy

**Terraform State Management**:
- State stored in HCP Terraform workspace
- Each run creates state version snapshot
- Rollback via Terraform Cloud UI or `terraform apply` with previous configuration

**Rollback Scenarios**:
1. **Configuration error**: Revert Terraform code, run `terraform apply`
2. **Failed deployment**: `terraform destroy` and start fresh
3. **Partial failure**: Manually delete failed resources, re-run `terraform apply`

### 7.2 Disaster Recovery

**RTO (Recovery Time Objective)**: <30 minutes
**RPO (Recovery Point Objective)**: <5 minutes (stateless application)

**DR Procedures**:
1. **Single instance failure**: ALB automatically routes to healthy instances (automatic, <30 seconds)
2. **AZ failure**: Traffic routes to instances in remaining AZs (automatic, <1 minute)
3. **Region failure**: Deploy to secondary region (manual, ~30 minutes with automation)

**Backup Requirements**:
- EBS snapshots: Not required (stateless nginx, configuration in Terraform)
- Terraform state: Automatically backed up in HCP Terraform
- Configuration: Version controlled in Git repository

---

## 8. Open Questions and Assumptions

### 8.1 Assumptions

1. **Domain name**: Assumed domain/subdomain is available for HTTPS certificate
2. **Traffic volume**: Assumed moderate traffic (<1000 requests/second)
3. **Content**: Nginx serves default welcome page (no custom application)
4. **Maintenance windows**: Assumed maintenance can occur during business hours
5. **Budget**: Assumed ~$300-500/month budget is acceptable
6. **Region**: ap-southeast-2 is correct region (not multi-region)

### 8.2 Questions for User Clarification

1. **HTTPS Requirement**: Confirm domain name for ACM certificate provisioning
2. **Instance Count**: 3 instances (one per AZ) or different count?
3. **Instance Type**: t3.small or different size based on traffic expectations?
4. **Custom Content**: Will custom nginx configuration or content be deployed?
5. **Auto Scaling**: Accept manual instance management or require ASG module creation?
6. **Monitoring**: Email address for CloudWatch alarm notifications?
7. **Compliance**: Any specific compliance requirements (PCI-DSS, HIPAA, SOC2)?

---

## 9. Next Steps

### Immediate Actions

1. **Review research findings with stakeholders**
2. **Confirm architecture decisions and assumptions**
3. **Resolve open questions (Section 8.2)**
4. **Proceed to `/speckit.tasks` for task breakdown**
5. **Begin implementation with Phase 1 components**

### Implementation Sequence

1. **Planning Phase** (current):
   - ✅ Research completed
   - 🔄 Create data-model.md (minimal for infrastructure)
   - 🔄 Create quickstart.md with deployment instructions
   - 🔄 Update agent context

2. **Task Generation Phase** (next):
   - Run `/speckit.tasks` to generate implementation tasks
   - Review and sequence tasks by phase/priority

3. **Implementation Phase**:
   - Run `/speckit.implement` to generate Terraform code
   - Test in ephemeral workspace
   - Deploy to sandbox environment

4. **Validation Phase**:
   - Execute functional and security tests
   - Validate against success criteria
   - Document any deviations or issues

---

## 10. References

### Module Documentation
- VPC Module: app.terraform.io/hashi-demos-apj/vpc/aws (v6.5.0)
- EC2 Module: app.terraform.io/hashi-demos-apj/ec2-instance/aws (v6.1.4)
- ALB Module: app.terraform.io/hashi-demos-apj/alb/aws (v10.1.0)

### AWS Documentation
- [Application Load Balancer Documentation](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/)
- [VPC Security Best Practices](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-best-practices.html)
- [EC2 User Guide](https://docs.aws.amazon.com/ec2/)
- [AWS Well-Architected Framework - Security Pillar](https://docs.aws.amazon.com/wellarchitected/latest/security-pillar/)

### Security Resources
- [OWASP Top 10 2021](https://owasp.org/Top10/)
- [CIS AWS Foundations Benchmark](https://www.cisecurity.org/benchmark/amazon_web_services)
- [AWS WAF Documentation](https://docs.aws.amazon.com/waf/)

### Terraform Resources
- [Terraform AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [HCP Terraform Documentation](https://developer.hashicorp.com/terraform/cloud-docs)
