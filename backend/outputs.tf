####################################
## VPC NETWORKING COMPONENTS CONFIGS
####################################
output "vpc_id" {
  value = module.vpc.vpc_id
}

output "igw" {
  value = module.vpc.igw
}

output "nat-gateway" {
  value = module.vpc.nat_1_id
}

output "web_sgroup" {
  value = module.sgroup.alb_public_sg_id
}

output "app_sgroup" {
  value = module.sgroup.app_private_sg_id
}

output "eip_id_" {
  value = module.vpc.eipid
}

output "nat-gateway_id" {
  value = module.vpc.nat_1_id
}

###############
# ASG OUTPUTS
output "asg_app_id" {
  value = module.asg.app_asg_id
}

output "asg_app_arn" {
  value = module.asg.app_asg_arn
}

# ALB Information for Testing
output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.alb.external_alb_dns
}

# ASG Information
output "asg_info" {
  description = "Auto Scaling Group information"
  value = {
    name = module.asg.asg_name
    arn  = module.asg.app_asg_arn
  }
}

# Session Manager Information
output "session_manager_instructions" {
  description = "How to connect to ASG instances via Session Manager"
  value = <<-EOT
SESSION MANAGER ACCESS - ASG MANAGED INSTANCES:

CURRENT ARCHITECTURE:
- ASG Managed: Min 1, Desired 2, Max 4 instances
- All instances managed by Auto Scaling Group
- Ubuntu 20.04 LTS with stress testing tools

1. AWS Console Method:
   - Go to EC2 Console -> Instances
   - Look for instances with Name "Private-ASG-instance"
   - Select any running instance
   - Click "Connect" -> "Session Manager" -> "Connect"

2. AWS CLI Method:
   # List ASG instances
   aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names ${module.asg.asg_name} --query "AutoScalingGroups[0].Instances[*].[InstanceId,LifecycleState]" --output table
   
   # Connect to any running instance
   aws ssm start-session --target [INSTANCE_ID_FROM_ABOVE]

3. Stress Test for ASG Scaling:
   # Connect to any ASG instance, then run:
   stress --cpu $$(nproc) --timeout 300s &
   
   # Expected behavior:
   # - 2 instances initially running
   # - High CPU triggers ASG to scale up to 3-4 instances
   # - Low CPU triggers scale down back to 1-2 instances
  EOT
}

output "db_secret_arn" {
  value = module.rds.db_secret_arn
  description = "ARN of the Secrets Manager secret for the database credentials"
}

output "user_pool_id" {
  value       = module.cognito.user_pool_id
  description = "The ID of the Cognito User Pool"
}

output "user_pool_client_id" {
  value       = module.cognito.user_pool_client_id
  description = "The ID of the Cognito User Pool Client"
}

output "user_pool_client_secret" {
  value       = module.cognito.user_pool_client_secret
  description = "The secret of the Cognito User Pool Client"
}

output "user_pool_domain" {
  value       = module.cognito.user_pool_domain
  description = "The domain of the Cognito User Pool"
}
