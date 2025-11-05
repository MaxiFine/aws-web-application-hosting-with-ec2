output "public_alb_id" {
  value = aws_lb.public_alb.id
}

output "external_alb_target_arn" {
  value = aws_lb_target_group.public_tgroup.arn
}

output "external_alb_zone_id" {
  description = "Zone ID of the Application Load Balancer"
  value = aws_lb.public_alb.zone_id
}

output "external_alb_dns" {
  description = "DNS name of the Application Load Balancer"
  value = aws_lb.public_alb.dns_name
}

output "external_alb_arn" {
  description = "ARN of the Application Load Balancer"
  value = aws_lb.public_alb.arn
}

