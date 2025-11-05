output "s3_bucket_id" {
  description = "The ID of the S3 bucket"
  value       = module.frontend.s3_bucket_id
}

output "s3_bucket_arn" {
  description = "The ARN of the S3 bucket"
  value       = module.frontend.s3_bucket_arn
}

output "cloudfront_domain_name" {
  description = "The domain name of the CloudFront distribution"
  value       = module.frontend.cloudfront_domain_name
}

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.backend.alb_dns_name
}

output "user_pool_id" {
  description = "The ID of the Cognito User Pool"
  value       = module.backend.user_pool_id
}

output "user_pool_client_id" {
  description = "The ID of the Cognito User Pool Client"
  value       = module.backend.user_pool_client_id
}

output "user_pool_domain" {
  description = "The domain of the Cognito User Pool"
  value       = module.backend.user_pool_domain
}