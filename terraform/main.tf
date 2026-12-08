terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

data "aws_vpc" "selected" {
  default = true
}

resource "null_resource" "env_deployment" {
  triggers = {
    workspace = terraform.workspace
    vpc_id    = data.aws_vpc.selected.id
    cidr      = data.aws_vpc.selected.cidr_block
  }
}
