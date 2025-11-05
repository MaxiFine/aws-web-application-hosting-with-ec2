output "cw_scale_name" {
  value = aws_cloudwatch_metric_alarm.scale_up_alarm.alarm_name
}

output "cw_scale_up" {
    value = aws_cloudwatch_metric_alarm.scale_up_alarm.alarm_name
  
}