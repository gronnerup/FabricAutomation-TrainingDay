output "resource_group_name" {
  value = local.resource_group_name
}

output "capacity_name" {
  value = azurerm_fabric_capacity.this.name
}

output "capacity_id" {
  description = "The capacity id in Fabric (not the Azure resource id)."
  value       = module.workspace.capacity_id
}

output "workspace_name" {
  description = "The fabric-cicd and Fabric CLI pipelines target this name."
  value       = module.workspace.name
}

output "workspace_id" {
  value = module.workspace.id
}
