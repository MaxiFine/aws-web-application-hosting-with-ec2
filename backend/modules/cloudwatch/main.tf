/**
  CloudWatch alarms for ASG scaling.
  - scale_up_alarm: CPU > 70% avg for 1 period triggers scale-up policy
  - scale_down_alarm: CPU < 15% avg for 2 periods triggers scale-down policy

  Inputs: asg_name, scale_up_policy_arn, scale_down_policy_arn, tags
*/

# CloudWatch Alarms for Auto Scaling
# Scale UP alarm - when CPU utilization is high on ASG instances
resource "aws_cloudwatch_metric_alarm" "scale_up_alarm" {
  alarm_name          = "asg-scale-up-alarm"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "1"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "60"
  statistic           = "Average"
  threshold           = "70"
  alarm_description   = "This metric monitors ASG instances CPU utilization for scale up"
  alarm_actions       = [var.scale_up_policy_arn]

  dimensions = {
    AutoScalingGroupName = var.asg_name
  }

  tags = merge(var.tags, {
    Name = "ASG-Scale-Up-Alarm"
    ResourceName = "CloudWatch-Scale-Up"
  })
}

# Scale DOWN alarm - when CPU utilization is low on ASG instances
resource "aws_cloudwatch_metric_alarm" "scale_down_alarm" {
  alarm_name          = "asg-scale-down-alarm"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "120"
  statistic           = "Average"
  threshold           = "15"
  alarm_description   = "This metric monitors ASG instances CPU utilization for scale down"
  alarm_actions       = [var.scale_down_policy_arn]

  dimensions = {
    AutoScalingGroupName = var.asg_name
  }

  tags = merge(var.tags, {
    Name = "ASG-Scale-Down-Alarm"
    ResourceName = "CloudWatch-Scale-Down"
  })
}
