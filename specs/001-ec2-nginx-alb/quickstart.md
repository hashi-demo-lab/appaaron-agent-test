# Quickstart Guide: EC2 Nginx with Application Load Balancer

**Feature**: 001-ec2-nginx-alb
**Date**: 2025-11-05
**Estimated Setup Time**: 15-20 minutes

## Prerequisites

Before deploying this infrastructure, ensure you have:

### Required Access

- [x] AWS Account with administrative access to ap-southeast-2 region
- [x] HCP Terraform organization membership: `hashi-demos-apj`
- [x] HCP Terraform project access: `sandbox`
- [x] HCP Terraform workspace: `sandbox_appaaron-agent-test`
- [x] Git repository: `appaaron-agent-test`

### Required Tools

- [x] Terraform CLI >= 1.8 installed locally
- [x] AWS CLI configured (optional, for verification)
- [x] Git installed and configured
- [x] GitHub CLI (`gh`) for repository operations (optional)

### Required Configurations

- [x] HCP Terraform token configured (`TFE_TOKEN` environment variable)
- [x] AWS credentials configured at HCP Terraform workspace level (via variable sets)
- [x] Domain name for HTTPS certificate (or use self-signed for testing)

---

## Quick Start (5 Steps)

### Step 1: Clone Repository and Create Feature Branch

```bash
# Clone repository (if not already cloned)
git clone https://github.com/YOUR_ORG/appaaron-agent-test.git
cd appaaron-agent-test

# Ensure you're on the feature branch
git checkout 001-ec2-nginx-alb

# Verify branch
git branch --show-current  # Should show: 001-ec2-nginx-alb
```

### Step 2: Configure Variables

Create and populate the `sandbox.auto.tfvars` file:

```bash
# Copy example file
cp sandbox.auto.tfvars.example sandbox.auto.tfvars

# Edit with your values
vim sandbox.auto.tfvars
```

**Required Variables** (see `sandbox.auto.tfvars.example` for full list):

```hcl
# sandbox.auto.tfvars
environment         = "sandbox"
vpc_cidr            = "10.0.0.0/16"
availability_zones  = ["ap-southeast-2a", "ap-southeast-2b", "ap-southeast-2c"]
instance_type       = "t3.small"
domain_name         = "nginx.example.com"  # Replace with your domain
project_name        = "nginx-alb"
```

### Step 3: Configure HCP Terraform Backend

The `override.tf` file is already configured for HCP Terraform cloud backend:

```hcl
# override.tf (already created)
terraform {
  cloud {
    organization = "hashi-demos-apj"
    workspaces {
      name    = "sandbox_appaaron-agent-test"
      project = "sandbox"
    }
  }
}
```

### Step 4: Initialize and Validate

```bash
# Configure Terraform credentials
mkdir -p ~/.terraform.d
cat > ~/.terraform.d/credentials.tfrc.json << EOF
{
  "credentials": {
    "app.terraform.io": {
      "token": "${TFE_TOKEN}"
    }
  }
}
EOF

# Initialize Terraform (downloads modules and providers)
terraform init

# Validate configuration syntax
terraform validate

# Format code (should already be formatted by pre-commit)
terraform fmt -check
```

**Expected Output**:
```
Initializing Terraform Cloud...
Initializing modules...
Terraform has been successfully initialized!

Success! The configuration is valid.

The configuration files are properly formatted.
```

### Step 5: Deploy Infrastructure

```bash
# Preview changes (this will create a plan in HCP Terraform)
terraform plan

# Review plan output in terminal or HCP Terraform UI
# Plan will show: ~65 resources to create

# Apply changes (requires approval in HCP Terraform UI or auto-approve if configured)
terraform apply

# Deployment will take approximately 8-10 minutes
```

**Deployment Progress**:
1. VPC and networking (2-3 minutes): Subnets, Internet Gateway, NAT Gateways
2. Security and IAM (1 minute): Security groups, IAM roles, KMS keys
3. Storage (30 seconds): S3 buckets for logs
4. Compute (3-4 minutes): EC2 instances with user data bootstrap
5. Load balancing (2-3 minutes): ALB, listeners, target groups
6. Monitoring (1 minute): CloudWatch logs and alarms

---

## Verification Steps

### 1. Verify ALB DNS Name

```bash
# Get ALB DNS name from Terraform output
terraform output alb_dns_name

# Example output:
# nginx-alb-1234567890.ap-southeast-2.elb.amazonaws.com
```

### 2. Test HTTP Access (Will Redirect to HTTPS)

```bash
# Test HTTP access (should redirect to HTTPS)
curl -I http://$(terraform output -raw alb_dns_name)

# Expected: HTTP/1.1 301 Moved Permanently
# Location: https://nginx-alb-1234567890.ap-southeast-2.elb.amazonaws.com/
```

### 3. Test HTTPS Access (Requires Valid Certificate)

```bash
# Test HTTPS access (may show certificate warning if self-signed)
curl -k https://$(terraform output -raw alb_dns_name)

# Expected: nginx welcome page HTML
```

### 4. Check Target Health

```bash
# Using AWS CLI (optional)
aws elbv2 describe-target-health \
  --target-group-arn $(terraform output -raw target_group_arn) \
  --region ap-southeast-2

# Expected: 3 targets with "State": "healthy"
```

### 5. Verify Multi-AZ Deployment

```bash
# Check instance distribution
terraform output instance_private_ips

# Expected:
# {
#   "ap-southeast-2a" = "10.0.11.x"
#   "ap-southeast-2b" = "10.0.12.x"
#   "ap-southeast-2c" = "10.0.13.x"
# }
```

---

## Common Operations

### Access EC2 Instances (Systems Manager Session Manager)

**NO SSH REQUIRED** - Use AWS Systems Manager Session Manager:

```bash
# List instances
aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=nginx-*" \
  --query "Reservations[].Instances[].[InstanceId,Tags[?Key=='Name'].Value|[0],State.Name]" \
  --output table \
  --region ap-southeast-2

# Start session (replace INSTANCE_ID with actual ID)
aws ssm start-session --target INSTANCE_ID --region ap-southeast-2

# Once connected, check nginx status
sudo systemctl status nginx

# View nginx logs
sudo tail -f /var/log/nginx/access.log
```

### View CloudWatch Logs

```bash
# View VPC Flow Logs
aws logs tail /aws/vpc/flowlogs --follow --region ap-southeast-2

# View nginx access logs
aws logs tail /aws/ec2/nginx/access --follow --region ap-southeast-2

# View nginx error logs
aws logs tail /aws/ec2/nginx/error --follow --region ap-southeast-2
```

### Check CloudWatch Alarms

```bash
# List all alarms
aws cloudwatch describe-alarms \
  --alarm-name-prefix nginx \
  --region ap-southeast-2

# Get alarm status
aws cloudwatch describe-alarm-history \
  --alarm-name nginx-high-5xx-errors \
  --region ap-southeast-2 \
  --max-records 5
```

### Update Infrastructure

```bash
# Modify variables in sandbox.auto.tfvars
vim sandbox.auto.tfvars

# Preview changes
terraform plan

# Apply changes
terraform apply

# Rolling updates will recreate instances one at a time
```

### Scale Instances (Manual)

**Increase Instance Count**:

Edit `locals.tf` to add more availability zones or modify instance count logic, then:

```bash
terraform plan
terraform apply
```

**Decrease Instance Count**:

Reduce availability zones or instance count in `locals.tf`, then:

```bash
terraform plan
terraform apply
# Instances will be gracefully deregistered (30 second delay)
```

---

## Monitoring and Observability

### CloudWatch Dashboard

Access CloudWatch dashboard via AWS Console:

1. Navigate to CloudWatch → Dashboards
2. Open dashboard: `nginx-alb-dashboard`
3. View metrics:
   - ALB request count, response time, 5xx errors
   - EC2 CPU utilization, network traffic
   - Target group healthy/unhealthy host count

### CloudWatch Alarms

Alarms configured:

| Alarm Name | Threshold | Action |
|------------|-----------|--------|
| `alb-high-5xx-errors` | >10 errors in 10 min | SNS notification |
| `alb-unhealthy-targets` | Any unhealthy target | SNS notification |
| `nginx-high-cpu` | CPU >80% for 10 min | SNS notification |
| `nginx-status-check-failed` | Status check failure | SNS notification |

### SNS Notifications

Subscribe to SNS topic for alarm notifications:

```bash
# Get SNS topic ARN
terraform output sns_topic_arn

# Subscribe email address
aws sns subscribe \
  --topic-arn $(terraform output -raw sns_topic_arn) \
  --protocol email \
  --notification-endpoint your-email@example.com \
  --region ap-southeast-2

# Confirm subscription via email
```

### ALB Access Logs

Access logs stored in S3 bucket:

```bash
# Get S3 bucket name
terraform output alb_logs_bucket_name

# List logs
aws s3 ls s3://$(terraform output -raw alb_logs_bucket_name)/

# Download recent logs
aws s3 sync s3://$(terraform output -raw alb_logs_bucket_name)/ ./logs/ --exclude "*" --include "$(date +%Y/%m/%d)/*"

# Analyze logs with AWS Athena (optional)
# See: https://docs.aws.amazon.com/athena/latest/ug/application-load-balancer-logs.html
```

---

## Troubleshooting

### Issue: ALB Returns 503 Service Unavailable

**Cause**: No healthy targets in target group

**Resolution**:
```bash
# Check target health
aws elbv2 describe-target-health \
  --target-group-arn $(terraform output -raw target_group_arn) \
  --region ap-southeast-2

# If targets are unhealthy, check:
# 1. Security group rules (EC2 should allow HTTP from ALB)
terraform output security_group_alb_id
terraform output security_group_ec2_id

# 2. Nginx service status on instances
aws ssm start-session --target INSTANCE_ID --region ap-southeast-2
sudo systemctl status nginx

# 3. Check instance logs
sudo journalctl -u nginx -n 50
```

### Issue: Cannot Access ALB DNS Name

**Cause**: DNS propagation or security group misconfiguration

**Resolution**:
```bash
# Test with curl verbose mode
curl -v http://$(terraform output -raw alb_dns_name)

# Check ALB security group allows port 80/443 from your IP
aws ec2 describe-security-groups \
  --group-ids $(terraform output -raw security_group_alb_id) \
  --region ap-southeast-2

# Verify ALB is in "active" state
aws elbv2 describe-load-balancers \
  --load-balancer-arns $(terraform output -raw alb_arn) \
  --region ap-southeast-2 \
  --query "LoadBalancers[0].State"
```

### Issue: Terraform Apply Fails

**Cause**: Various (permissions, resource limits, configuration errors)

**Resolution**:
```bash
# Check Terraform validate
terraform validate

# Check for drift
terraform plan -refresh-only

# Review HCP Terraform run logs
# Go to: app.terraform.io/hashi-demos-apj/workspaces/sandbox_appaaron-agent-test/runs

# Common issues:
# - AWS credential permissions
# - Service quotas (EC2 limits, EIP limits)
# - Resource naming conflicts
# - Module version compatibility
```

### Issue: High Costs

**Cause**: NAT Gateways, ALB, or EC2 instances running 24/7

**Resolution**:
```bash
# Check current costs in AWS Cost Explorer
# Largest cost drivers:
# 1. NAT Gateways: ~$129/month (3 gateways)
# 2. ALB: ~$22/month base + LCU charges
# 3. EC2 instances: ~$57/month (3x t3.small)

# Cost optimization options:
# 1. Use single NAT Gateway (sandbox only): Save $86/month
# 2. Use t3.micro instances: Save $28/month
# 3. Reduce to 2 AZs: Save ~$50/month

# To reduce costs, edit variables and re-apply:
vim sandbox.auto.tfvars
terraform plan
terraform apply
```

---

## Cleanup

### Destroy Infrastructure

```bash
# Preview resources to be destroyed
terraform plan -destroy

# Destroy all resources (requires confirmation)
terraform destroy

# Alternatively, use HCP Terraform UI:
# 1. Navigate to workspace: sandbox_appaaron-agent-test
# 2. Settings → Destruction and Deletion → Queue destroy plan
# 3. Confirm destruction

# Note: Some resources may have deletion protection enabled (ALB)
# Disable via AWS Console or Terraform if needed
```

**Estimated Destruction Time**: 5-8 minutes

**Resources Destroyed** (in order):
1. Monitoring (CloudWatch alarms, SNS topics, log groups)
2. Load Balancing (target attachments, listeners, target groups, ALB)
3. Compute (EC2 instances, IAM instance profiles)
4. Security (security groups, IAM roles)
5. Storage (S3 buckets - may require manual deletion if not empty)
6. Networking (NAT Gateways, Internet Gateway, subnets, VPC)
7. Encryption (KMS keys - 30-day deletion window)

### Manual Cleanup (If Needed)

Some resources may require manual deletion:

```bash
# Empty S3 buckets before deletion
aws s3 rm s3://$(terraform output -raw alb_logs_bucket_name) --recursive
aws s3 rb s3://$(terraform output -raw alb_logs_bucket_name)

# Delete log groups if terraform destroy fails
aws logs delete-log-group --log-group-name /aws/vpc/flowlogs --region ap-southeast-2
aws logs delete-log-group --log-group-name /aws/ec2/nginx/access --region ap-southeast-2
aws logs delete-log-group --log-group-name /aws/ec2/nginx/error --region ap-southeast-2

# Cancel KMS key deletion (if accidentally deleted)
aws kms cancel-key-deletion --key-id $(terraform output -raw kms_key_id) --region ap-southeast-2
```

---

## Next Steps

### Production Readiness

To prepare for production deployment:

1. **HTTPS Certificate**: Obtain valid ACM certificate for your domain
2. **DNS Configuration**: Create Route53 record pointing to ALB DNS name
3. **WAF Deployment**: Enable AWS WAF with managed rule sets
4. **Auto Scaling**: Request ASG module from platform team for dynamic scaling
5. **Backup Strategy**: Implement automated AMI backups
6. **Disaster Recovery**: Document DR procedures and test failover
7. **Security Hardening**: Enable GuardDuty, Security Hub, Inspector

### Monitoring Enhancements

1. **Custom Metrics**: Publish application-specific metrics to CloudWatch
2. **Log Analysis**: Set up CloudWatch Logs Insights queries
3. **Alerting**: Refine alarm thresholds based on baseline metrics
4. **Dashboards**: Create custom CloudWatch dashboards for operations team

### Cost Optimization

1. **Reserved Instances**: Purchase RIs for long-running instances
2. **Savings Plans**: Evaluate compute savings plans
3. **VPC Endpoints**: Implement S3, CloudWatch, and SSM endpoints to reduce NAT Gateway data transfer
4. **Log Lifecycle**: Adjust log retention periods based on compliance requirements

---

## Additional Resources

### Documentation
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [HCP Terraform](https://developer.hashicorp.com/terraform/cloud-docs)
- [AWS Application Load Balancer](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/)
- [AWS Systems Manager Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager.html)

### Support
- HCP Terraform Issues: Create ticket in HCP Terraform UI
- AWS Support: Open case in AWS Support Center
- Platform Team: Contact via internal channels

### Training
- [HashiCorp Terraform Certification](https://www.hashicorp.com/certification/terraform-associate)
- [AWS Solutions Architect Associate](https://aws.amazon.com/certification/certified-solutions-architect-associate/)
- [Terraform Best Practices](https://www.terraform-best-practices.com/)
