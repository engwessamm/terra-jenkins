terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

locals {
  env = terraform.workspace
}

resource "aws_vpc" "main" {
  cidr_block = local.env == "prod" ? "10.20.0.0/16" : local.env == "stg" ? "10.10.0.0/16" : "10.0.0.0/16"

  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "${var.project_name}-${local.env}-vpc"
    Environment = local.env
    ManagedBy   = "Jenkins-Terraform-CD"
  }
}
