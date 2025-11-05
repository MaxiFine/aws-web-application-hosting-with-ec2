terraform {

  backend "s3" {
    bucket       = "account-vending-terraform-state"
    key          = "day-one-backend/terraform.tfstate"
    region       = "eu-west-1"
    use_lockfile = true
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