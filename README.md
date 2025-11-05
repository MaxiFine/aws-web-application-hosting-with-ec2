# 🚀 AWS Infrastructure with Terraform

This project provisions a complete AWS web application scenario using Terraform, split into clear modules:

- Backend: VPC, Security Groups, IAM, ASG/ALB, RDS, CloudWatch, backend S3
- Frontend: Private S3 + CloudFront (OAC), optional ALB origin for `/api/*`
- Lambda@Edge: Cognito PKCE auth gateway at CloudFront viewer-request
- Scripts/Files: EC2 bootstrap script (`scripts/user_data.sh`) and static site assets (`files/`)

See the annotated project tree below for layout, and the sections that follow for setup and operations.


---

## 📊 Architecture Diagram
![WEB APP EC2 SCENARIO](day2-architecture.png)

---

## 📂 Project Structure

```
.
├── README.md
├── backend                       # Backend infrastructure stack
│   ├── README.md
│   ├── main.tf
│   ├── modules                   # Modular backend components
│   │   ├── alb                   # Application Load Balancer
│   │   ├── asg                   # Auto Scaling Group (EC2 + user_data)
│   │   ├── cloudwatch            # Metrics & logging setup
│   │   ├── cognito               # Cognito User Pool + App Client + Domain
│   │   ├── iam                   # IAM roles and instance profiles
│   │   ├── rds                   # RDS instance resource
│   │   ├── s3                    # S3 bucket for backend artifacts/logs
│   │   ├── sgroup                # Security Groups
│   │   └── vpc                   # Networking (VPC, subnets, gateways, routes)
│   ├── outputs.tf
│   ├── providers.tf
│   └── variables.tf
├── backend.tf                    # Terraform backend configuration
├── day2-architecture.png         # Architecture diagram
├── files                         # Static frontend files (synced to S3)
│   ├── index.html
│   ├── items.html
│   ├── script.js
│   └── README.md
├── frontend                      # Frontend infrastructure stack
│   ├── README.md
│   ├── main.tf
│   ├── modules
│   │   ├── cloudfront            # CDN distribution (S3 default origin + /api/* to ALB)
│   │   └── s3                    # Private S3 bucket with OAC and policy
│   ├── outputs.tf
│   └── variables.tf
├── lambda_edge                   # Lambda@Edge auth gateway
│   ├── README.md
│   ├── lambda_functions
│   │   ├── index.mjs             # Viewer-request handler
│   │   └── lib                   # Helpers: config, pkce, routes, utils
│   ├── main.tf
│   ├── outputs.tf
│   ├── providers.tf
│   └── variables.tf
├── main.tf                       # Root module — orchestrates frontend & backend
├── outputs.tf                    # Root-level outputs
├── scripts                       # Scripts used during EC2 provisioning
│   └── user_data.sh              # User data script for deploying backend
├── terraform.tfvars              # Variable values (e.g., region, AMI)
└── variables.tf                  # Root-level variables
```

## ✅ Prerequisites
- Terraform >= v1.12.2
- AWS CLI configured with appropriate credentials
- AWS account with necessary permissions
- S3 bucket for terraform state managements
---

## 📘 Variable reference

The following is a concise reference of variables defined in [`variables.tf`](variables.tf). Defaults shown are development-friendly; adjust in `terraform.tfvars` for your environment.

### General
- `region` (string, default: `eu-west-1`)
  - AWS region for deployment. Regional resources (VPC, ALB, RDS, S3) are created here. Validates like `eu-west-1`.
- `project_name` (string, default: `web-application`)
  - Short identifier used in names and tags. 3–15 characters, letters/numbers/hyphens.
- `tags` (map(string), default: `{ Environment = "Development", Project = "Web-EC2-Scenario", ManagedBy = "Terraform" }`)
  - Common resource tags applied across modules.

### Network
- `vpc_cidr` (string, default: `10.0.0.0/16`)
  - CIDR for the VPC.
- `public_subnets` (list(string), default: `["10.0.1.0/24", "10.0.2.0/24"]`)
  - Public subnet CIDRs (non-empty list of valid IPv4 CIDRs).
- `private_subnets` (list(string), default: `["10.0.3.0/24", "10.0.4.0/24"]`)
  - Private subnet CIDRs (non-empty list of valid IPv4 CIDRs).

### EC2
- `instance_name` (string, default: `web-ec2-instance`)
  - Name for EC2 instances.
- `instance_type` (string, default: `t2.micro`)
  - EC2 instance type (format family.size, e.g., `t3.micro`).
- `ami_id` (string, default: empty)
  - Optional custom AMI ID (must match `ami-...` if provided).

### Database (RDS)
- `db_settings` (object)
  - `username` (default: `postgres`): DB admin username.
  - `name` (default: `web_scenario_db`): Database name.
  - `engine` (default: `postgres`): One of `postgres`, `mysql`, `mariadb`.
  - `engine_version` (default: `15.8` for postgres): Engine version.
  - `instance_class` (default: `db.t3.micro`): RDS instance class.
  - `storage_type` (default: `gp2`): One of `gp2`, `gp3`, `io1`, `io2`.
  - `allocated_storage` (default: `20`): Storage in GB (>= 20).
  - `identifier_name` (default: `web-scenario-db-instance`): RDS identifier.
  - `multi_az_deployment` (default: `true`): Enable Multi-AZ for HA.

### Application and DB Ports
- `app_port` (number, default: `8080`)
  - Port your application listens on behind the ALB.
- `db_port` (number, default: `5432`)
  - Database port (e.g., 5432 Postgres, 3306 MySQL).

### ALB Health Check
- `alb_health_check_path` (string, default: `/api/health`)
  - Path used by the ALB to check target instance health. Must start with `/`.

### CloudFront
- `cloudfront_price_class` (string, default: `PriceClass_100`)
  - CloudFront price class: `PriceClass_100`, `PriceClass_200`, or `PriceClass_All`.
- `default_root_object` (string, default: `index.html`)
  - Default object at distribution root (no leading slash).
- `cloudfront_alias` (string, default: `cdn.example.com`)
  - Optional CNAME alias for the distribution (must be a valid DNS name or empty).

### Cognito (User Pool and Client)
- `user_pool_settings` (object)
  - `auto_verified_attributes` (default: `["email"]`)
  - `username_attributes` (default: `["email"]`)
  - `password_policy` (object)
    - `min_length` (default: `8`), `require_uppercase`, `require_lowercase`, `require_numbers`, `require_symbols`, `temp_validity_days`
  - `user_pool_schema` (list of objects)
    - Default includes `email` (required) and optional `role` attributes.
- `cognito_client_config` (object) — PKCE public client (no secret)
  - `generate_secret` (default: `false`) — must remain false for PKCE.
  - `oauth_settings` (object)
    - `allowed_flows` (default includes `code`) and `allowed_flows_user_pool = true`
    - `allowed_scopes`: `email`, `openid`, `aws.cognito.signin.user.admin`, `profile`
    - `supported_identity_providers`: `["COGNITO"]`
    - `explicit_auth_flows`: includes `ALLOW_USER_PASSWORD_AUTH`, `ALLOW_USER_SRP_AUTH`, `ALLOW_REFRESH_TOKEN_AUTH`
    - `callback_urls`/`logout_urls`: must start with http(s)
  - `token_validity` (object)
    - `refresh_token` (days), `access_token` (hours), `id_token` (hours); units must be one of `minutes|hours|days`.
- `managed_login_version` (string, default: `1`)
  - Cognito managed login experience version (`1` or `2`).

### Auth Protected Routes
- `protected_rules` (list(object{ prefix, methods }))
  - Segment-aware matching. A non-wildcard `prefix` matches the exact path or that path followed by `/`. Use `/*` for all and `/path/*` for a subtree. Empty `methods` means protect all methods for that prefix.
  - Default protects POST `/api/items` and all methods for `/items.html`.

### Example `terraform.tfvars`:
```hcl
region       = "eu-west-1"
project_name = "web-application"

vpc_cidr        = "10.0.0.0/16"
public_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnets = ["10.0.3.0/24", "10.0.4.0/24"]

instance_name = "web-ec2-instance"
instance_type = "t3.micro"
# ami_id      = "ami-0123abcd4567ef89" # optional

db_settings = {
  username            = "postgres"
  name                = "web_scenario_db"
  engine              = "postgres"
  engine_version      = "15.8"
  instance_class      = "db.t3.micro"
  storage_type        = "gp2"
  allocated_storage   = 20
  identifier_name     = "web-scenario-db-instance"
  multi_az_deployment = true
}

app_port = 8080
db_port  = 5432

alb_health_check_path = "/api/health"

cloudfront_price_class = "PriceClass_100"
default_root_object    = "index.html"
# cloudfront_alias     = "cdn.example.com" # optional CNAME

user_pool_settings = {
  auto_verified_attributes = ["email"]
  username_attributes      = ["email"]
  password_policy = {
    min_length         = 8
    require_uppercase  = true
    require_lowercase  = true
    require_numbers    = true
    require_symbols    = true
    temp_validity_days = 7
  }
  user_pool_schema = [
    { name = "email", attribute_data_type = "String", mutable = false, required = true },
    { name = "role",  attribute_data_type = "String", mutable = false, required = false }
  ]
}

cognito_client_config = {
  generate_secret = false
  oauth_settings = {
    allowed_flows                = ["code"]
    allowed_scopes               = ["email", "openid", "aws.cognito.signin.user.admin", "profile"]
    allowed_flows_user_pool      = true
    supported_identity_providers = ["COGNITO"]
    explicit_auth_flows          = [
      "ALLOW_USER_PASSWORD_AUTH",
      "ALLOW_USER_SRP_AUTH",
      "ALLOW_REFRESH_TOKEN_AUTH",
    ]
    callback_urls = [
      "http://localhost:4200/oauth2/code",
      "https://example.com/oauth2/code",
    ]
    logout_urls = [
      "http://localhost:4200/logout",
      "https://example.com/logout",
    ]
  }
  token_validity = {
    refresh_token = 30
    access_token  = 6
    id_token      = 6
    refresh_unit  = "days"
    access_unit   = "hours"
    id_unit       = "hours"
  }
}

managed_login_version = "1"

protected_rules = [
  { prefix = "/api/items", methods = ["POST"] },
  { prefix = "/items.html", methods = [] },
]
```

## ℹ️ Module overview
- `backend/` provisions VPC, security, compute (ASG/ALB), data (RDS), logging, and IAM.
- `frontend/` provisions a private S3 bucket and a CloudFront distribution with OAC. `/api/*` routes to the ALB.
- `lambda_edge/` packages and deploys a viewer-request Lambda@Edge for authentication (Cognito PKCE) and injects Authorization headers to origin for protected routes.

### Backend application deployment
- Use `scripts/user_data.sh` to bootstrap and deploy your backend application on EC2 instances during first boot (e.g., install runtime, pull artifacts from S3/ECR, configure and start the service).
- Customize that script to suit your app; it is intended to run as the instance user-data script used by the Auto Scaling Group's Launch Template.

### Frontend content deployment
- Place your static assets in the `files/` directory (e.g., `index.html`, `script.js`, images). Terraform uploads this directory recursively to the S3 bucket.
- Set the `default_root_object` variable (e.g., `index.html`) so CloudFront serves your app at the root path.
- After changes to `files/`, re-run `terraform apply` to sync. CloudFront propagation and caching can take several minutes to reflect updates.

## 🔄 Typical developer loop
1. Edit static files under `files/` → apply to sync content to S3 via `aws_s3_object`.
2. Adjust protected routes in `lambda_edge/lambda_functions/lib/routes.mjs` → apply to update behavior.
3. Update backend (e.g., ASG user_data, ALB) → apply; CloudFront propagation can take minutes.


## 🚀 Deployment Steps

Before you begin: ensure the prerequisites below (Terraform, AWS credentials/permissions, and regional notes) are satisfied.

1. Initialize Terraform
```bash
terraform init
```

2. Validate configuration
```bash
terraform validate
```

3. Preview changes
```bash
terraform plan -var-file="terraform.tfvars"
```

4. Apply changes
```bash
terraform apply -var-file="terraform.tfvars"
```

5. Destroy resources (when needed)
```bash
terraform destroy -var-file="terraform.tfvars"
```

---

## 🧯 Troubleshooting & teardown

### Error deleting Lambda Function (replicated Lambda@Edge)
If `terraform destroy` fails with an error like:

> InvalidParameterValueException: Lambda was unable to delete ... because it is a replicated function. Please see our documentation for Deleting Lambda@Edge Functions and Replicas.

Cause: Lambda@Edge versions are replicated to CloudFront edge locations and cannot be deleted while they are associated with a CloudFront distribution. Deleting must follow an un-associate → wait → delete sequence.

Quick fix
- Simply rerun `terraform destroy`. CloudFront and Lambda@Edge replication/disassociation is eventually consistent; repeated destroy attempts often succeed once propagation catches up.

If it persists after several attempts
- Remove the Lambda@Edge associations from the CloudFront behaviors, apply, wait for propagation, then destroy the Lambda versions in us-east-1 and rerun `terraform destroy`.

