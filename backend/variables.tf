variable "project_name" {
  description = "Project name for resource naming and tagging"
  type        = string
}

variable "region" {
  description = "AWS region for deployment"
  type        = string
}

variable "tags" {
  description = "A map of tags to assign to the resource"
  type        = map(string)
}

variable "instance_name" {
  description = "Name of ec2 instance"
  type        = string
}

variable "instance_type" {
  description = "ec2 instance type"
  type        = string
}


variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "public_subnets" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
}

variable "private_subnets" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
}

variable "ami_id" {
  type        = string
  description = "AMI ID to use for EC2 instances."
}

variable "app_port" {
  description = "Port the application runs on (e.g., 80, 443, or 8080)"
  type        = number
}

variable "db_port" {
  description = "Database port number (e.g., 5432 for PostgreSQL, 3306 for MySQL)"
  type        = number
}

variable "alb_health_check_path" {
  description = "Path used by the ALB to perform health checks on target instances"
  type        = string
}

variable "db_settings" {
  description = "Database configuration settings for RDS instance"
  type = object({
    username            = string
    name                = string
    engine              = string
    engine_version      = string
    instance_class      = string
    storage_type        = string
    allocated_storage   = number
    identifier_name     = string
    multi_az_deployment = bool
  })
}

variable "user_pool_settings" {
  description = "Configuration for Cognito user pool, including verification, username attributes, password policy, and schema"
  type = object({
    auto_verified_attributes = list(string)
    username_attributes      = list(string)
    password_policy = object({
      min_length         = number
      require_uppercase  = bool
      require_lowercase  = bool
      require_numbers    = bool
      require_symbols    = bool
      temp_validity_days = number
    })
    user_pool_schema = list(object({
      name                = string
      attribute_data_type = string
      mutable             = bool
      required            = bool
    }))
  })
}

variable "cognito_client_config" {
  description = "Full configuration for Cognito user pool client"
  type = object({
    generate_secret = bool
    oauth_settings = object({
      allowed_flows                = list(string)
      allowed_scopes               = list(string)
      allowed_flows_user_pool      = bool
      supported_identity_providers = list(string)
      explicit_auth_flows          = list(string)
      callback_urls                = list(string)
      logout_urls                  = list(string)
    })
    token_validity = object({
      refresh_token = number
      access_token  = number
      id_token      = number
      refresh_unit  = string
      access_unit   = string
      id_unit       = string
    })
  })
}

variable "managed_login_version" {
  description = "Cognito managed login version"
  type        = string
}
