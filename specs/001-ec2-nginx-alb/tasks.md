# Tasks: EC2 Instance with Nginx and Application Load Balancer

**Input**: Design documents from `/workspace/specs/001-ec2-nginx-alb/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, quickstart.md

**Tests**: Tests are NOT explicitly requested in the feature specification, so test tasks are NOT included.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

Infrastructure as Code (Terraform) project at repository root:
- Core files: `main.tf`, `variables.tf`, `outputs.tf`, `providers.tf`, `terraform.tf`, `locals.tf`
- Configuration: `override.tf`, `sandbox.auto.tfvars`, `sandbox.auto.tfvars.example`
- Support files: `user-data.sh`, `.gitignore`, `.pre-commit-config.yaml`, `README.md`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and Terraform configuration structure

- [ ] T001 Create .gitignore for Terraform project in /workspace/.gitignore
- [ ] T002 [P] Create terraform.tf with required providers and version constraints in /workspace/terraform.tf
- [ ] T003 [P] Create providers.tf with AWS provider configuration for ap-southeast-2 in /workspace/providers.tf
- [ ] T004 [P] Create locals.tf with common tags and availability zone mappings in /workspace/locals.tf
- [ ] T005 [P] Create variables.tf with all input variable declarations in /workspace/variables.tf
- [ ] T006 [P] Create outputs.tf with ALB DNS, VPC ID, and instance IDs in /workspace/outputs.tf
- [ ] T007 [P] Create override.tf with HCP Terraform cloud backend configuration in /workspace/override.tf
- [ ] T008 [P] Create sandbox.auto.tfvars.example with example variable values in /workspace/sandbox.auto.tfvars.example
- [ ] T009 [P] Create .pre-commit-config.yaml with terraform hooks configuration in /workspace/.pre-commit-config.yaml

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core security and IAM infrastructure that MUST be complete before ANY user story can be implemented

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [ ] T010 [P] Create KMS key resource for EBS encryption with rotation enabled in /workspace/main.tf
- [ ] T011 [P] Create KMS key resource for S3 encryption with rotation enabled in /workspace/main.tf
- [ ] T012 [P] Create S3 bucket for ALB access logs with encryption and lifecycle policy in /workspace/main.tf
- [ ] T013 [P] Create IAM policy for Systems Manager Session Manager permissions in /workspace/main.tf
- [ ] T014 [P] Create IAM policy for CloudWatch Logs write permissions in /workspace/main.tf
- [ ] T015 Create IAM role for EC2 instances with trust policy in /workspace/main.tf
- [ ] T016 Attach IAM policies to EC2 instance role in /workspace/main.tf
- [ ] T017 Create IAM instance profile for EC2 instances in /workspace/main.tf
- [ ] T018 [P] Create user-data.sh bootstrap script for nginx installation in /workspace/user-data.sh

**Checkpoint**: Foundation ready - user story implementation can now begin in parallel

---

## Phase 3: User Story 1 - Deploy Web Server Infrastructure (Priority: P1) 🎯 MVP

**Goal**: Deploy functioning nginx web server behind ALB accessible via HTTP, with health checks confirming instance health

**Independent Test**: Access ALB DNS name via HTTP and verify nginx welcome page returns HTTP 200 status

**Functional Requirements Addressed**:
- FR-001: Provision EC2 instances in ap-southeast-2
- FR-002: Install and configure nginx
- FR-003: Configure nginx on port 80
- FR-004: Provision ALB in ap-southeast-2
- FR-005: Configure ALB to listen on port 80
- FR-006: Create target group with health checks
- FR-007: Allow HTTP from internet to ALB
- FR-008: Allow traffic from ALB to EC2
- FR-009: Deploy across multiple AZs
- FR-010: Use VPC with public/private subnets
- FR-011: Output ALB DNS name
- FR-012: Nginx starts automatically on boot

### VPC and Networking for User Story 1

- [ ] T019 [P] [US1] Implement VPC module with multi-AZ configuration using hashi-demos-apj/vpc/aws v6.5.0 in /workspace/main.tf
- [ ] T020 [P] [US1] Configure public subnets (10.0.1-3.0/24) for ALB across 3 AZs in VPC module block /workspace/main.tf
- [ ] T021 [P] [US1] Configure private subnets (10.0.11-13.0/24) for EC2 across 3 AZs in VPC module block /workspace/main.tf
- [ ] T022 [P] [US1] Enable NAT Gateways (one per AZ) for high availability in VPC module block /workspace/main.tf
- [ ] T023 [P] [US1] Enable DNS hostnames and support in VPC module block /workspace/main.tf

### EC2 Instances for User Story 1

- [ ] T024 [US1] Create security group for EC2 instances allowing HTTP from ALB only in /workspace/main.tf
- [ ] T025 [US1] Implement EC2 module with for_each loop for 3 AZs using hashi-demos-apj/ec2-instance/aws v6.1.4 in /workspace/main.tf
- [ ] T026 [US1] Configure EC2 user data with nginx bootstrap script reference in EC2 module block /workspace/main.tf
- [ ] T027 [US1] Configure EBS root volume encryption with KMS key in EC2 module block /workspace/main.tf
- [ ] T028 [US1] Attach IAM instance profile to EC2 instances in EC2 module block /workspace/main.tf
- [ ] T029 [US1] Configure EC2 security group ingress rules (HTTP from ALB security group) in EC2 module block /workspace/main.tf
- [ ] T030 [US1] Configure EC2 security group egress rules (HTTPS, HTTP, DNS, NTP) in EC2 module block /workspace/main.tf

### Application Load Balancer for User Story 1

- [ ] T031 [US1] Create security group for ALB allowing HTTP/HTTPS from internet in /workspace/main.tf
- [ ] T032 [US1] Configure ALB security group egress to EC2 security group only in ALB security group block /workspace/main.tf
- [ ] T033 [US1] Implement ALB module using hashi-demos-apj/alb/aws v10.1.0 in /workspace/main.tf
- [ ] T034 [US1] Configure ALB in public subnets across 3 AZs in ALB module block /workspace/main.tf
- [ ] T035 [US1] Create HTTP listener (port 80) with forward action to target group in ALB module block /workspace/main.tf
- [ ] T036 [US1] Configure target group with HTTP protocol and port 80 in ALB module block /workspace/main.tf
- [ ] T037 [US1] Configure health check (path /, interval 30s, threshold 2) in target group block /workspace/main.tf
- [ ] T038 [US1] Enable ALB access logs to S3 bucket in ALB module block /workspace/main.tf
- [ ] T039 [US1] Create target group attachments for all 3 EC2 instances in /workspace/main.tf

### Configuration and Variables for User Story 1

- [ ] T040 [US1] Populate sandbox.auto.tfvars with required variable values for testing in /workspace/sandbox.auto.tfvars
- [ ] T041 [US1] Add VPC outputs (vpc_id, public_subnets, private_subnets) to outputs.tf
- [ ] T042 [US1] Add EC2 outputs (instance_ids, private_ips) to outputs.tf
- [ ] T043 [US1] Add ALB outputs (dns_name, arn, target_group_arn) to outputs.tf
- [ ] T044 [US1] Add security group outputs (alb_sg_id, ec2_sg_id) to outputs.tf

**Checkpoint**: At this point, User Story 1 should be fully functional - nginx accessible via ALB HTTP endpoint with healthy targets

---

## Phase 4: User Story 2 - Ensure High Availability (Priority: P2)

**Goal**: Infrastructure resilient to single instance failures with ALB automatically routing to healthy instances only

**Independent Test**: Stop one EC2 instance and verify ALB continues routing traffic to remaining healthy instances without user impact

**Functional Requirements Addressed** (already implemented in US1, validation focus):
- FR-009: Multi-AZ deployment (verify failover behavior)
- FR-006: Health checks (verify unhealthy detection)

**Note**: High availability infrastructure was implemented in User Story 1 (multi-AZ, multiple instances, health checks). This phase adds validation, monitoring, and operational improvements.

### Health Check Validation for User Story 2

- [ ] T045 [P] [US2] Create CloudWatch alarm for unhealthy target count in /workspace/main.tf
- [ ] T046 [P] [US2] Create CloudWatch alarm for ALB 5xx errors in /workspace/main.tf
- [ ] T047 [P] [US2] Create SNS topic for CloudWatch alarm notifications in /workspace/main.tf
- [ ] T048 [US2] Configure alarm actions to send notifications to SNS topic in alarm blocks /workspace/main.tf

### High Availability Documentation for User Story 2

- [ ] T049 [US2] Document multi-AZ failover behavior in /workspace/README.md
- [ ] T050 [US2] Document health check parameters and thresholds in /workspace/README.md
- [ ] T051 [US2] Document recovery procedures for instance failures in /workspace/README.md

**Checkpoint**: At this point, User Stories 1 AND 2 are complete - infrastructure is highly available with automated failover and alerting

---

## Phase 5: User Story 3 - Monitor Infrastructure Health (Priority: P3)

**Goal**: Comprehensive monitoring and logging for proactive issue detection and troubleshooting

**Independent Test**: Access CloudWatch metrics and verify ALB request count, target response time, healthy host count, and EC2 CPU/network metrics are being collected

**Functional Requirements Addressed**:
- Monitoring and observability for all infrastructure components

### CloudWatch Monitoring for User Story 3

- [ ] T052 [P] [US3] Enable VPC Flow Logs to CloudWatch Logs with 30-day retention in /workspace/main.tf
- [ ] T053 [P] [US3] Create CloudWatch log group for VPC Flow Logs in /workspace/main.tf
- [ ] T054 [P] [US3] Create CloudWatch log group for nginx access logs in /workspace/main.tf
- [ ] T055 [P] [US3] Create CloudWatch log group for nginx error logs in /workspace/main.tf
- [ ] T056 [P] [US3] Create CloudWatch alarm for high EC2 CPU utilization (>80%) in /workspace/main.tf
- [ ] T057 [P] [US3] Create CloudWatch alarm for EC2 status check failures in /workspace/main.tf

### Logging Infrastructure for User Story 3

- [ ] T058 [US3] Configure CloudWatch agent installation in user-data.sh for log shipping in /workspace/user-data.sh
- [ ] T059 [US3] Add CloudWatch Logs permissions to EC2 IAM policy for log writes in IAM policy block /workspace/main.tf

### Monitoring Outputs and Documentation for User Story 3

- [ ] T060 [US3] Add CloudWatch log group outputs to outputs.tf
- [ ] T061 [US3] Add SNS topic ARN output to outputs.tf
- [ ] T062 [US3] Document CloudWatch metrics and alarms in /workspace/README.md
- [ ] T063 [US3] Document log locations and access procedures in /workspace/README.md

**Checkpoint**: All user stories are now independently functional with complete monitoring and logging

---

## Phase 6: Security Hardening (HTTPS and Encryption)

**Purpose**: Implement HTTPS with TLS 1.3, HTTP-to-HTTPS redirect, and comprehensive security controls

**Note**: Based on security analysis from research.md, HTTPS is CRITICAL for production deployments

### HTTPS Configuration

- [ ] T064 [P] Create ACM certificate request for domain name in /workspace/main.tf
- [ ] T065 [P] Add domain_name variable with validation to variables.tf
- [ ] T066 Configure HTTPS listener (port 443) with TLS 1.3 policy in ALB module block /workspace/main.tf
- [ ] T067 Configure HTTP listener to redirect to HTTPS (301) in ALB module block /workspace/main.tf
- [ ] T068 Update ALB security group to allow HTTPS (443) from internet in ALB security group block /workspace/main.tf
- [ ] T069 Add certificate_arn output to outputs.tf

### Nginx Security Hardening

- [ ] T070 Configure nginx security headers (X-Frame-Options, CSP, HSTS) in /workspace/user-data.sh
- [ ] T071 Disable nginx server tokens in /workspace/user-data.sh
- [ ] T072 Configure nginx request size limits in /workspace/user-data.sh
- [ ] T073 Configure nginx rate limiting in /workspace/user-data.sh

**Checkpoint**: Infrastructure secured with HTTPS, encryption, and hardened nginx configuration

---

## Phase 7: Pre-commit and Documentation

**Purpose**: Automate code quality checks and generate comprehensive documentation

### Pre-commit Setup

- [ ] T074 Install pre-commit framework if not present (check in .git/hooks/pre-commit)
- [ ] T075 Configure git hooks to run pre-commit on commit in .git/hooks/pre-commit
- [ ] T076 Run terraform fmt on all Terraform files in /workspace/
- [ ] T077 Run terraform validate to check configuration syntax
- [ ] T078 Fix any validation errors or formatting issues identified

### Documentation Generation

- [ ] T079 Install terraform-docs tool for README generation
- [ ] T080 Generate README.md with terraform-docs from Terraform configuration
- [ ] T081 Add prerequisites section to README.md (HCP Terraform access, AWS credentials)
- [ ] T082 Add deployment instructions to README.md from quickstart.md
- [ ] T083 Add troubleshooting section to README.md
- [ ] T084 Add cost estimation section to README.md from research.md

**Checkpoint**: Code quality automated, documentation complete and up-to-date

---

## Phase 8: Testing and Validation

**Purpose**: Deploy to ephemeral workspace and validate all acceptance criteria

### Terraform Validation

- [ ] T085 Run terraform init to download modules and providers
- [ ] T086 Run terraform validate to verify syntax
- [ ] T087 Run terraform plan and review output for correctness
- [ ] T088 Verify plan shows ~65 resources to be created

### Ephemeral Workspace Testing

- [ ] T089 Configure TFE_TOKEN environment variable for HCP Terraform authentication
- [ ] T090 Create Terraform credentials file in ~/.terraform.d/credentials.tfrc.json
- [ ] T091 Create ephemeral HCP Terraform workspace: test-nginx-alb-{timestamp}
- [ ] T092 Configure workspace variables from sandbox.auto.tfvars for ephemeral workspace
- [ ] T093 Set workspace settings (auto-apply: true, auto-destroy: 2 hours)
- [ ] T094 Trigger terraform apply via HCP Terraform workspace
- [ ] T095 Monitor apply progress in HCP Terraform UI
- [ ] T096 Verify apply completes successfully (~8-10 minutes)

### Acceptance Testing (User Story 1)

- [ ] T097 Get ALB DNS name from Terraform outputs
- [ ] T098 Test HTTP access to ALB DNS name and verify nginx welcome page (SC-001)
- [ ] T099 Verify HTTP 200 response within 5 seconds (SC-001)
- [ ] T100 Check target group health and verify all 3 instances healthy (FR-006)
- [ ] T101 Verify nginx service active on all instances via SSM Session Manager (FR-012)
- [ ] T102 Verify deployment time was under 10 minutes (SC-005)
- [ ] T103 Verify all resources in ap-southeast-2 region (SC-006)

### Acceptance Testing (User Story 2 - High Availability)

- [ ] T104 Stop nginx service on one EC2 instance via SSM Session Manager
- [ ] T105 Wait 60 seconds for health check to detect unhealthy instance
- [ ] T106 Verify target group shows 2 healthy, 1 unhealthy instance
- [ ] T107 Test HTTP access continues working without errors (SC-003)
- [ ] T108 Verify health check detection within 30 seconds (SC-004)
- [ ] T109 Restart nginx service and verify instance returns to healthy state
- [ ] T110 Verify ALB distributes traffic across all 3 instances (SC-002)

### Acceptance Testing (User Story 3 - Monitoring)

- [ ] T111 Access CloudWatch Metrics in AWS Console for ALB
- [ ] T112 Verify ALB metrics: request count, target response time, healthy host count
- [ ] T113 Access CloudWatch Metrics for EC2 instances
- [ ] T114 Verify EC2 metrics: CPU utilization, network in/out, disk I/O
- [ ] T115 Trigger CloudWatch alarm by simulating high CPU or unhealthy targets
- [ ] T116 Verify SNS notification sent for alarm
- [ ] T117 Check VPC Flow Logs in CloudWatch Logs
- [ ] T118 Verify nginx access and error logs in CloudWatch Logs

### Security Testing

- [ ] T119 Attempt direct HTTP access to EC2 private IP and verify timeout (SC-007)
- [ ] T120 Verify EC2 instances have no public IPs assigned
- [ ] T121 Verify security groups allow only ALB → EC2 traffic
- [ ] T122 Verify EBS volumes show encrypted status with KMS key
- [ ] T123 Test Systems Manager Session Manager access to EC2 instances (no SSH)
- [ ] T124 Verify IAM instance profile has only required permissions

### HTTPS Testing (if configured)

- [ ] T125 Test HTTPS access to ALB DNS name and verify TLS 1.3 connection
- [ ] T126 Test HTTP access redirects to HTTPS with 301 status
- [ ] T127 Verify ACM certificate is valid and trusted
- [ ] T128 Check nginx security headers in HTTP response (X-Frame-Options, CSP, HSTS)

### Cleanup Ephemeral Workspace

- [ ] T129 Validate user confirms all tests passed
- [ ] T130 Create identical workspace variables in sandbox workspace
- [ ] T131 Queue destroy plan in ephemeral HCP Terraform workspace
- [ ] T132 Monitor destroy completion in HCP Terraform UI
- [ ] T133 Verify all resources destroyed successfully

**Checkpoint**: All acceptance criteria validated, infrastructure ready for sandbox deployment

---

## Phase 9: Sandbox Deployment

**Purpose**: Deploy validated infrastructure to persistent sandbox environment

### Sandbox Workspace Deployment

- [ ] T134 Verify sandbox workspace exists: sandbox_appaaron-agent-test
- [ ] T135 Verify workspace variables configured from ephemeral testing
- [ ] T136 Commit all Terraform code to feature branch: 001-ec2-nginx-alb
- [ ] T137 Push feature branch to remote repository
- [ ] T138 Verify HCP Terraform workspace connected to feature branch
- [ ] T139 Trigger terraform plan in sandbox workspace via VCS connection
- [ ] T140 Review plan output in HCP Terraform UI
- [ ] T141 Apply plan in sandbox workspace (manual approval if auto-apply disabled)
- [ ] T142 Monitor apply progress and verify successful completion
- [ ] T143 Verify ALB DNS name accessible and nginx serving traffic
- [ ] T144 Document ALB DNS name and access instructions

### Post-Deployment Validation

- [ ] T145 Run all acceptance tests (T097-T128) against sandbox workspace
- [ ] T146 Verify CloudWatch alarms configured and functional
- [ ] T147 Verify logs flowing to CloudWatch Logs
- [ ] T148 Subscribe email address to SNS topic for alarm notifications
- [ ] T149 Create CloudWatch dashboard for operational monitoring
- [ ] T150 Document access procedures for operations team

**Checkpoint**: Infrastructure deployed to sandbox, fully functional and monitored

---

## Phase 10: Final Documentation and Handoff

**Purpose**: Complete documentation and prepare for operations handoff

### Documentation Updates

- [ ] T151 Update README.md with actual ALB DNS name from sandbox deployment
- [ ] T152 Document workspace variable requirements and values
- [ ] T153 Document common operational tasks (access instances, view logs, scale)
- [ ] T154 Document troubleshooting procedures for common issues
- [ ] T155 Document cost breakdown and optimization recommendations
- [ ] T156 Create runbook for incident response procedures
- [ ] T157 Document disaster recovery and backup procedures

### Knowledge Transfer

- [ ] T158 Create quickstart video or walkthrough for operations team
- [ ] T159 Document known issues and limitations (no ASG, manual scaling)
- [ ] T160 Document future enhancements (HTTPS, WAF, Auto Scaling)
- [ ] T161 Create handoff document with all access credentials and procedures

### Cleanup and Optimization

- [ ] T162 Review Terraform code for any hardcoded values or secrets
- [ ] T163 Optimize resource tags for cost allocation and management
- [ ] T164 Review and optimize CloudWatch log retention periods
- [ ] T165 Review and optimize monitoring alarm thresholds based on baseline
- [ ] T166 Run terraform fmt one final time to ensure consistent formatting
- [ ] T167 Commit final documentation and push to feature branch

**Checkpoint**: Infrastructure fully documented, operations team trained, ready for production promotion

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3-5)**: All depend on Foundational phase completion
  - User Story 1 (Phase 3): Independent, can start after Foundational
  - User Story 2 (Phase 4): Builds on US1 infrastructure, adds HA validation
  - User Story 3 (Phase 5): Builds on US1/US2, adds monitoring
- **Security Hardening (Phase 6)**: Depends on US1 completion (modifies ALB and nginx)
- **Pre-commit (Phase 7)**: Can run anytime after code written
- **Testing (Phase 8)**: Depends on all implementation phases (1-7) complete
- **Sandbox Deployment (Phase 9)**: Depends on successful ephemeral testing (Phase 8)
- **Final Documentation (Phase 10)**: Depends on sandbox deployment complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) - No dependencies on other stories
- **User Story 2 (P2)**: Extends US1 infrastructure - adds validation and monitoring for HA features already implemented
- **User Story 3 (P3)**: Extends US1/US2 - adds comprehensive monitoring and logging infrastructure

### Within Each User Story

**User Story 1 Flow**:
1. VPC and networking (T019-T023) - All parallelizable [P]
2. Security groups (T024, T031-T032) - Sequential
3. EC2 instances (T025-T030) - Sequential after security group
4. ALB (T033-T039) - Sequential after EC2 and security groups
5. Configuration (T040-T044) - Parallelizable [P] after infrastructure

**User Story 2 Flow**:
1. CloudWatch alarms (T045-T048) - All parallelizable [P] except T048 (depends on T047)
2. Documentation (T049-T051) - Sequential

**User Story 3 Flow**:
1. CloudWatch infrastructure (T052-T057) - All parallelizable [P]
2. Logging configuration (T058-T059) - Sequential
3. Outputs and docs (T060-T063) - Sequential

### Parallel Opportunities

**Setup Phase** (9 tasks can run in parallel):
- T002-T009 marked [P] can all execute simultaneously

**Foundational Phase** (5 tasks can run in parallel):
- T010-T014, T018 marked [P] can execute simultaneously
- T015-T017 must run sequentially (role → attach policies → instance profile)

**User Story 1**:
- VPC tasks: T019-T023 [P] can run together
- EC2 tasks: T025-T030 sequential (depend on T024 security group)
- ALB tasks: T033-T039 sequential
- Config tasks: T040-T044 can run together after infrastructure

**User Story 2**:
- Alarms: T045-T046 [P] can run together
- SNS: T047 before T048
- Docs: T049-T051 sequential

**User Story 3**:
- CloudWatch: T052-T057 [P] can all run together
- Logging: T058-T059 sequential
- Outputs: T060-T063 sequential

**Security Hardening**:
- ACM cert and domain variable: T064-T065 [P] can run together
- Rest sequential

---

## Parallel Example: User Story 1 VPC Setup

```bash
# Launch all VPC configuration tasks together:
Task T019: "Implement VPC module with multi-AZ configuration"
Task T020: "Configure public subnets for ALB across 3 AZs"
Task T021: "Configure private subnets for EC2 across 3 AZs"
Task T022: "Enable NAT Gateways (one per AZ) for high availability"
Task T023: "Enable DNS hostnames and support"

# All 5 tasks work on same file (/workspace/main.tf) but different module blocks
# Can be executed by different agents/sessions in parallel
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001-T009)
2. Complete Phase 2: Foundational (T010-T018) - CRITICAL
3. Complete Phase 3: User Story 1 (T019-T044)
4. **STOP and VALIDATE**: Run acceptance tests (T097-T103)
5. Deploy to ephemeral workspace and verify
6. If successful, deploy to sandbox workspace

**MVP Delivers**: Functioning nginx behind ALB, accessible via HTTP, multi-AZ deployment, health checks working

### Incremental Delivery

1. **Foundation** (Phase 1-2): Setup + Security/IAM infrastructure
2. **MVP** (Phase 3): US1 - Basic web server infrastructure
3. **HA Enhancement** (Phase 4): US2 - Validate and monitor high availability
4. **Observability** (Phase 5): US3 - Full monitoring and logging
5. **Security** (Phase 6): HTTPS, encryption, hardening
6. **Polish** (Phase 7-10): Pre-commit, testing, documentation, deployment

Each increment adds value and can be deployed independently.

### Parallel Team Strategy

With multiple developers (after Foundational Phase 2 completes):

1. **Developer A**: User Story 1 (T019-T044) - Core infrastructure
2. **Developer B**: Setup Phase 7 (T074-T084) - Pre-commit and docs (can start early)
3. **Developer C**: User Story 3 (T052-T063) - Monitoring (can start after US1 infrastructure exists)

Then converge for:
4. **Team**: Security Hardening (Phase 6)
5. **Team**: Testing and Validation (Phase 8)
6. **Team**: Deployment and Handoff (Phase 9-10)

---

## Task Statistics

**Total Tasks**: 167
**Parallelizable Tasks**: 32 (marked with [P])
**Sequential Tasks**: 135

**Tasks by User Story**:
- Setup (Phase 1): 9 tasks
- Foundational (Phase 2): 9 tasks
- User Story 1 (Phase 3): 26 tasks - MVP
- User Story 2 (Phase 4): 7 tasks
- User Story 3 (Phase 5): 12 tasks
- Security Hardening (Phase 6): 10 tasks
- Pre-commit & Docs (Phase 7): 11 tasks
- Testing & Validation (Phase 8): 49 tasks
- Sandbox Deployment (Phase 9): 17 tasks
- Final Documentation (Phase 10): 17 tasks

**MVP Scope** (Phases 1-3): 44 tasks
**Full Implementation**: 167 tasks

---

## Notes

- [P] tasks = different file blocks or files, can execute in parallel
- [Story] label maps task to specific user story (US1, US2, US3)
- Each user story should be independently testable
- Commit after each logical task group or phase completion
- Stop at any checkpoint to validate story independently
- All file paths are absolute from repository root (/workspace/)
- Terraform validate and plan should be run frequently during implementation
- Pre-commit hooks will run automatically on commit (after Phase 7)
