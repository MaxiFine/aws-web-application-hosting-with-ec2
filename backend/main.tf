/**
  Backend stack for the web-ec2-scenario.

  What it provisions via modules:
  - iam: EC2 instance profile/roles (e.g., SSM)
  - vpc: VPC, public/private subnets
  - sgroup: Security groups for ALB, app, and DB
  - alb: Public ALB fronting the app on app_port
  - asg: EC2 Auto Scaling Group for the app, attached to ALB target group
  - cloudwatch: ASG scaling alarms/policies
  - s3: (supporting bucket if needed by app)
  - rds: Database instance and secrets
  - cognito: User pool, client, and domain

  Cross-module wiring highlights:
  - alb uses VPC outputs and the ALB SG from sgroup
  - asg uses private subnets, ALB target ARN, app SG from sgroup, IAM instance profile
  - rds uses DB SG from sgroup and private subnets from vpc
  - user_data for ASG is templated with RDS endpoint/secret and app_port

  Inputs (selected): project_name, region, tags, VPC/subnets, app_port, db_port,
  AMI id, db_settings, user_pool_settings, cognito_client_config, managed_login_version

*/
#### IAM Module ####
module "iam" {
  source = "./modules/iam"
  tags   = var.tags
}

#### VPC Module ####
module "vpc" {
  source          = "./modules/vpc"
  region          = var.region
  tags            = var.tags
  vpc_cidr        = var.vpc_cidr
  public_subnets  = var.public_subnets
  private_subnets = var.private_subnets
}

#### ALB  ########
module "alb" {
  source            = "./modules/alb"
  project_name      = var.project_name
  tags              = var.tags
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  alb_public_sg_id  = module.sgroup.alb_public_sg_id
  app_port          = var.app_port
  alb_health_check_path = var.alb_health_check_path
}

## SECURITY GROUPS MODULE ####
module "sgroup" {
  source       = "./modules/sgroup"
  project_name = var.project_name
  tags         = var.tags
  vpc_id       = module.vpc.vpc_id
  vpc_cidr     = module.vpc.vpc_cidr
  app_port     = var.app_port
  db_port      = var.db_port

}

#### ASG Module ####
module "asg" {
  source               = "./modules/asg"
  tags                 = var.tags
  vpc_id               = module.vpc.vpc_id
  private_subnet_ids   = module.vpc.private_subnet_ids
  public_alb_arn       = module.alb.external_alb_target_arn
  app_private_sg_id    = module.sgroup.app_private_sg_id
  iam_instance_profile = module.iam.ssm_instance_profile_name
  ami_id               = var.ami_id
  user_data = templatefile("${path.root}/scripts/user_data.sh", {
    db_endpoint   = module.rds.rds_instance_endpoint
    db_name       = module.rds.db_name
    db_secret_arn = module.rds.db_secret_arn
    app_port      = var.app_port
  })
}

## CLOUDWATCH MODULE ####
module "cloudwatch" {
  source = "./modules/cloudwatch"

  asg_name              = module.asg.asg_name
  scale_up_policy_arn   = module.asg.scale_up_policy_arn
  scale_down_policy_arn = module.asg.scale_down_policy_arn

  tags = var.tags
}

## S3 MODULE ####
module "s3" {
  source = "./modules/s3"
}


## RDS MODULE ####
module "rds" {
  source        = "./modules/rds"
  db_sg_id      = module.sgroup.db_sg_id
  db_subnet_ids = module.vpc.private_subnet_ids
  tags          = var.tags
  db_settings   = var.db_settings
}

## COGNITO MODULE ####
module "cognito" {
  source                = "./modules/cognito"
  project_name          = var.project_name
  tags                  = var.tags
  user_pool_settings    = var.user_pool_settings
  cognito_client_config = var.cognito_client_config
  managed_login_version = var.managed_login_version
}
