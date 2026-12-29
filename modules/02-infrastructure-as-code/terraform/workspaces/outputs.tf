output "capacity_id" {
  description = "The capacity id in Fabric."
  value       = module.workspace.capacity_id
}

output "workspace_name" {
  description = "The fabric-cicd and Fabric CLI pipelines target this name."
  value       = module.workspace.name
}

output "workspace_id" {
  value = module.workspace.id
}
