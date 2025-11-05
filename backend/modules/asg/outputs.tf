output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.private_asg.name
}

output "asg_arn" {
  description = "ARN of the Auto Scaling Group"
  value       = aws_autoscaling_group.private_asg.arn
}

output "scale_up_policy_arn" {
  description = "ARN of the scale up policy"
  value       = aws_autoscaling_policy.private_scale_ec2_policy.arn
}

output "scale_down_policy_arn" {
  description = "ARN of the scale down policy"  
  value       = aws_autoscaling_policy.private_reduce_ec2_policy.arn
}

output "launch_template_id" {
  description = "ID of the launch template"
  value       = aws_launch_template.private_asg_template.id
}

output "app_asg_arn" {
  value = aws_autoscaling_group.private_asg.arn
}
output "app_asg_id" {
  value = aws_autoscaling_group.private_asg.id
}

output "private_asg_instance_arn" {
  value = aws_launch_template.private_asg_template.arn
}


output "app_increase_policy_arn" {
  value = aws_autoscaling_policy.private_scale_ec2_policy.arn
}
output "app_reduce_policy_arn" {
  value = aws_autoscaling_policy.private_reduce_ec2_policy.arn
}


