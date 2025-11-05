variable "project_name" {
  description = "Project name for resource naming and tagging"
  type        = string
}

variable "tags" {
  description = "A map of tags to assign to resources"
  type        = map(string)
  default     = {}
}

variable "vpc_id" {
  description = "The ID of the VPC"
  type        = string
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs"
  type        = list(string)
}

variable "alb_public_sg_id" {
  description = "The ID of the security group associated with the public-facing Application Load Balancer (ALB)."
  type        = string
}

variable "app_port" {
  description = "Port the application runs on (e.g., 80, 443, or 8080)"
  type        = number
}

variable "alb_health_check_path" {
  description = "Path used by the ALB to perform health checks on target instances"
  type        = string
}