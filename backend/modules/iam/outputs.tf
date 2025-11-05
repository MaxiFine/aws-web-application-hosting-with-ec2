output "ssm_instance_profile_name" {
  description = "IAM instance profile name for Session Manager access"
  value       = aws_iam_instance_profile.ssm_profile.name
}

output "ssm_instance_profile_arn" {
  description = "IAM instance profile ARN for Session Manager access"
  value       = aws_iam_instance_profile.ssm_profile.arn
}

output "ssm_role_name" {
  description = "IAM role name for Session Manager access"
  value       = aws_iam_role.ssm_role.name
}

output "ssm_role_arn" {
  description = "IAM role ARN for Session Manager access"
  value       = aws_iam_role.ssm_role.arn
}
