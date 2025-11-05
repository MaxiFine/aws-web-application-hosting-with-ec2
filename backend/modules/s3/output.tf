#---------------------------
# Outputs
# #---------------------------
output "web_scenario_bucket_name" {
  value = aws_s3_bucket.web_scenario_bucket.bucket
}
