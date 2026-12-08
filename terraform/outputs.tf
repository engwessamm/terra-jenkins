output "workspace" {
  value = terraform.workspace
}

output "vpc_id" {
  value = data.aws_vpc.selected.id
}

output "vpc_cidr" {
  value = data.aws_vpc.selected.cidr_block
}
