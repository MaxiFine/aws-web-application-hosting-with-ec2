# AWS Web Application Infrastructure

A highly available, auto-scaling web application infrastructure on AWS featuring Application Load Balancer, Auto Scaling Groups, and RDS PostgreSQL database.

## 🏗️ Architecture Overview

This infrastructure deploys a 3-tier web application architecture with the following components:

### Architecture Diagram
```
Internet
    │
    ▼
┌─────────────────┐
│ Application     │  (Public Subnet)
│ Load Balancer   │  
│ (ALB)          │  
└─────────────────┘
    │
    ▼
┌─────────────────┐
│ Auto Scaling    │  (Private Subnet)
│ Group           │  Min: 1, Desired: 2, Max: 4
│ Ubuntu 20.04    │  
│ Web Servers     │  
└─────────────────┘
    │
    ▼
┌─────────────────┐
│ RDS PostgreSQL  │  (Private Subnet)
│ Multi-AZ        │  Managed Passwords
│ Database        │  
└─────────────────┘
```

## 🌐 Network Architecture

### VPC Configuration
- **CIDR Block**: `10.0.0.0/16`
- **Availability Zones**: 2 AZs for high availability
- **Internet Gateway**: Provides internet access
- **NAT Gateway**: Enables outbound internet for private subnets

### Subnet Layout
| Subnet Type | CIDR | Purpose |
|-------------|------|---------|
| Public Subnet 1 | `10.0.1.0/24` | ALB, NAT Gateway |
| Public Subnet 2 | `10.0.2.0/24` | ALB (Multi-AZ) |
| Private Subnet 1 | `10.0.3.0/24` | Web Servers |
| Private Subnet 2 | `10.0.4.0/24` | Web Servers, RDS |

## 🔄 Traffic Flow

### Inbound Traffic Flow
1. **Internet → ALB**: External users access the application
2. **ALB → EC2 Instances**: Load balancer distributes traffic to healthy instances
3. **EC2 → RDS**: Application servers connect to database

### Security Groups
- **Public ALB Security Group**: Allows HTTP (80) and HTTPS (443) from internet
- **Private App Security Group**: Allows HTTP/HTTPS only from ALB
- **Database Security Group**: Allows PostgreSQL (5432) only from app instances

## 🚀 Components Details

### Application Load Balancer (ALB)
- **Type**: Internet-facing
- **Listeners**: HTTP (Port 80), HTTPS (Port 443) ready
- **Health Checks**: HTTP on port 80, path `/`
- **Target Type**: Auto Scaling Group instances

### Auto Scaling Group (ASG)
- **Instance Type**: `t3.micro`
- **AMI**: Ubuntu 20.04 LTS (`ami-0910be1e1d214d762`)
- **Capacity**: Min 1, Desired 2, Max 4 instances
- **Scaling Triggers**: CPU utilization (>70% scale up, <30% scale down)
- **Health Checks**: ELB + EC2 health checks

### RDS PostgreSQL
- **Engine**: PostgreSQL 15.8
- **Instance Class**: `db.t3.micro`
- **Storage**: 20GB GP2, encrypted
- **Multi-AZ**: Enabled for high availability
- **Backup**: 7-day retention
- **Authentication**: AWS managed master password

### CloudWatch Monitoring
- **CPU Utilization**: Monitors ASG instances
- **Scale Up Alarm**: CPU > 70% for 2 consecutive periods
- **Scale Down Alarm**: CPU < 30% for 2 consecutive periods

## 🔧 Installation & Deployment

### Prerequisites
- AWS CLI configured with appropriate permissions
- Terraform >= 1.0
- Access to AWS account with VPC, EC2, RDS, and IAM permissions

### Deployment Steps

1. **Clone and Navigate**
   ```bash
   cd web-ec2-scenarion/backend
   ```

2. **Initialize Terraform**
   ```bash
   terraform init
   ```

3. **Plan Deployment**
   ```bash
   terraform plan
   ```

4. **Deploy Infrastructure**
   ```bash
   terraform apply
   ```

5. **Get Outputs**
   ```bash
   terraform output
   ```

## 🔍 Accessing the Infrastructure

### 1. Web Application Access

**Via Browser:**
```bash
# Get ALB DNS name
terraform output alb_dns_name

# Access in browser
http://[ALB_DNS_NAME]
```

**Via curl:**
```bash
curl -v http://$(terraform output -raw alb_dns_name)
```

### 2. Server Instance Access (Session Manager)

**List Running Instances:**
```bash
# Get ASG name
ASG_NAME=$(terraform output -raw asg_info | grep name | cut -d'"' -f4)

# List instances
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names $ASG_NAME \
  --query "AutoScalingGroups[0].Instances[*].[InstanceId,LifecycleState]" \
  --output table
```

**Connect via AWS CLI:**
```bash
# Connect to any running instance
aws ssm start-session --target [INSTANCE_ID]
```

**Connect via AWS Console:**
1. Go to EC2 Console → Instances
2. Find instances with name "Private-ASG-instance"
3. Select instance → Connect → Session Manager → Connect

### 3. Database Access

**From EC2 Instance:**
```bash
# First, connect to any ASG instance via Session Manager
aws ssm start-session --target [INSTANCE_ID]

# Inside the instance, get database credentials
SECRET_ARN=$(aws rds describe-db-instances \
  --db-instance-identifier web-app-db \
  --query "DBInstances[0].MasterUserSecret.SecretArn" \
  --output text)

# Get database endpoint
DB_ENDPOINT=$(aws rds describe-db-instances \
  --db-instance-identifier web-app-db \
  --query "DBInstances[0].Endpoint.Address" \
  --output text)

# Get credentials from Secrets Manager
DB_CREDENTIALS=$(aws secretsmanager get-secret-value \
  --secret-id $SECRET_ARN \
  --query SecretString --output text)

# Extract username and password
DB_USER=$(echo $DB_CREDENTIALS | jq -r .username)
DB_PASS=$(echo $DB_CREDENTIALS | jq -r .password)

# Connect to PostgreSQL
psql -h $DB_ENDPOINT -U $DB_USER -d postgres
```

## 🧪 Testing & Validation

### 1. Load Balancer Testing
```bash
# Test ALB response
curl -I http://$(terraform output -raw alb_dns_name)

# Expected: HTTP/1.1 200 OK
```

### 2. Auto Scaling Testing
```bash
# Connect to an instance
aws ssm start-session --target [INSTANCE_ID]

# Generate high CPU load
stress --cpu $(nproc) --timeout 300s &

# Monitor scaling activity
aws autoscaling describe-scaling-activities \
  --auto-scaling-group-name [ASG_NAME] \
  --max-items 5
```

### 3. Database Connectivity Testing
```bash
# From within an EC2 instance
psql -h [DB_ENDPOINT] -U [DB_USER] -d postgres -c "SELECT version();"
```

### 4. Health Check Validation
```bash
# Check ALB target health
aws elbv2 describe-target-health \
  --target-group-arn [TARGET_GROUP_ARN]
```

## 📊 Monitoring & Observability

### CloudWatch Metrics
- **ALB Metrics**: Request count, response time, error rates
- **ASG Metrics**: Instance count, CPU utilization
- **RDS Metrics**: Database connections, CPU, storage

### Log Locations
- **ALB Access Logs**: Can be enabled to S3
- **EC2 Logs**: CloudWatch Logs agent installed
- **RDS Logs**: Error logs, slow query logs available

## 🔒 Security Features

### Network Security
- **Private Subnets**: Application and database tiers isolated
- **Security Groups**: Least privilege access rules
- **NACLs**: Additional network-level protection

### Access Control
- **IAM Roles**: EC2 instances use IAM roles, no hardcoded credentials
- **Session Manager**: Secure shell access without SSH keys
- **RDS Managed Passwords**: Automatic password rotation

### Encryption
- **EBS Volumes**: Encrypted at rest
- **RDS Storage**: Encrypted at rest
- **In-Transit**: HTTPS/TLS for web traffic

## 🛠️ Maintenance & Operations

### Scaling Operations
```bash
# Manual scaling
aws autoscaling set-desired-capacity \
  --auto-scaling-group-name [ASG_NAME] \
  --desired-capacity 3

# Update scaling policies
aws autoscaling put-scaling-policy \
  --auto-scaling-group-name [ASG_NAME] \
  --policy-name scale-up \
  --scaling-adjustment 1
```

### Database Maintenance
```bash
# Create manual snapshot
aws rds create-db-snapshot \
  --db-instance-identifier web-app-db \
  --db-snapshot-identifier manual-snapshot-$(date +%Y%m%d)

# Modify instance class
aws rds modify-db-instance \
  --db-instance-identifier web-app-db \
  --db-instance-class db.t3.small \
  --apply-immediately
```

## 📋 Troubleshooting

### Common Issues

**ALB Returns 503 Error:**
- Check target group health: `aws elbv2 describe-target-health --target-group-arn [ARN]`
- Verify security groups allow traffic from ALB to instances
- Check ASG has healthy instances

**Cannot Connect to Database:**
- Verify security groups allow port 5432 from app instances
- Check RDS instance status: `aws rds describe-db-instances`
- Verify credentials from Secrets Manager

**Session Manager Connection Fails:**
- Check IAM role has SSM permissions
- Verify SSM agent is running: `sudo systemctl status amazon-ssm-agent`
- Check VPC endpoints for SSM (if no internet access)

**Auto Scaling Not Working:**
- Check CloudWatch alarms: `aws cloudwatch describe-alarms`
- Verify scaling policies exist
- Check ASG capacity limits

### Useful Commands
```bash
# Check infrastructure status
terraform refresh && terraform show

# View all resources
aws resourcegroupstaggingapi get-resources \
  --resource-type-filters "AWS::EC2::Instance" "AWS::RDS::DBInstance"

# Clean up (WARNING: Destroys everything)
terraform destroy
```

## 💰 Cost Optimization

### Resource Costs (Approximate Monthly)
- **EC2 Instances**: 2 × t3.micro = ~$16/month
- **ALB**: ~$20/month
- **RDS**: db.t3.micro = ~$15/month
- **NAT Gateway**: ~$45/month
- **EBS Storage**: ~$4/month

### Cost Reduction Tips
1. Use Spot Instances for non-critical workloads
2. Enable RDS backup deletion for dev environments
3. Right-size instances based on actual usage
4. Consider VPC endpoints to reduce NAT Gateway costs


## 📝 Notes

- Instance user data installs Apache, AWS CLI, PostgreSQL client, and stress testing tools
- All instances are automatically registered/deregistered from ALB via ASG
- Database credentials are automatically managed by AWS
- Infrastructure follows AWS Well-Architected Framework principles
