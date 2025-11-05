/**
  IAM setup for EC2 Session Manager and app access.
  - EC2 role assumed by instances
  - Attachments: AmazonSSMManagedInstanceCore, SecretsManagerReadWrite, CloudWatchAgentServerPolicy
  - Instance profile for launching EC2 with the role

  Inputs: tags
  Outputs: ssm_instance_profile_name (used by ASG launch template)
*/

# IAM role for Session Manager access
resource "aws_iam_role" "ssm_role" {
  name = "EC2-SSM-RoleAccess"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(var.tags, {
    Name = "EC2-SSM-Role"
    Purpose = "Session Manager Access"
  })
}

# Attach AWS managed policy for Session Manager
resource "aws_iam_role_policy_attachment" "ssm_managed_instance" {
  role       = aws_iam_role.ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Attach policy for Secrets Manager access (for RDS credentials)
resource "aws_iam_role_policy_attachment" "secrets_manager_read" {
  role       = aws_iam_role.ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/SecretsManagerReadWrite"
}

# Attach CloudWatch agent policy for monitoring
resource "aws_iam_role_policy_attachment" "cloudwatch_agent" {
  role       = aws_iam_role.ssm_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

# Create instance profile
resource "aws_iam_instance_profile" "ssm_profile" {
  name = "ec2-ssm-profile-access"
  role = aws_iam_role.ssm_role.name

  tags = merge(var.tags, {
    Name = "EC2-SSM-Profile"
    Purpose = "Session Manager Access"
  })
}