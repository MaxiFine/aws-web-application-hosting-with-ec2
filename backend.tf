terraform {


    backend "s3" {
      bucket       = "test-practice-bucket-terraform-state"
      key          = "web-app-ec2/terraform.tfstate"
      region       = "eu-west-1"
      dynamodb_table = "terraform-state-locks"
  
    }
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region
}

provider "aws" {
  region = var.region
  alias  = "primary"
}

provider "aws" {
  region = "us-east-1"
  alias  = "us_east_1"
}