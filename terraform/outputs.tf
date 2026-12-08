output "workspace" {
  value = terraform.workspace
}

output "planned_vpc_cidr" {
  value = local.selected_cidr
}

output "deployment_status" {
  value = "Applied successfully in workspace '${terraform.workspace}' (${local.selected_cidr})"
}
