/**
  Backend support S3 bucket for the web-ec2-scenario.
  - Creates a uniquely named bucket using random_pet suffix
  - Enables bucket versioning

  Inputs: bucket_name
  Outputs: bucket name/id (implicit via resource)
*/

# ===========================
# Backend Bucket
# ===========================
resource "random_pet" "this" {
  length    = 1
  separator = "-"
}

resource "aws_s3_bucket" "web_scenario_bucket" {
  bucket = "${var.bucket_name}-${random_pet.this.id}"
}


# Enable Versioning on Bucket
resource "aws_s3_bucket_versioning" "web_scenario_bucket" {
  bucket = aws_s3_bucket.web_scenario_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

