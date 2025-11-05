variable "scale_up_policy_arn" {
  description = "ARN of the Auto Scaling scale-up policy"
  type        = string
}

variable "scale_down_policy_arn" {
  description = "ARN of the Auto Scaling scale-down policy"
  type        = string
}

variable "asg_name" {
  description = "Name of the Auto Scaling Group"
  type        = string
}

variable "static_instance_ids" {
  description = "List of static EC2 instance IDs to monitor"
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "A map of tags to assign to the resource"
  type        = map(string)
}