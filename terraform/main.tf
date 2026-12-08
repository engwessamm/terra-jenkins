terraform {
  required_version = ">= 1.3.0"

  required_providers {
    null = {
      source  = "hashicorp/null"
      version = "~> 3.2"
    }
  }
}

locals {
  env_cidrs = {
    dev  = "10.0.0.0/16"
    stg  = "10.10.0.0/16"
    prod = "10.20.0.0/16"
  }
  selected_cidr = lookup(local.env_cidrs, terraform.workspace, "10.99.0.0/16")
}

resource "null_resource" "workspace_state" {
  triggers = {
    workspace = terraform.workspace
    cidr_block = local.selected_cidr
    managed_by = "Jenkins-Terraform-CD"
  }
}
