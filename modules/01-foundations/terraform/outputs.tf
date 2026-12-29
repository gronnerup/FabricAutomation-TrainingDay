output "resource_group_name" {
  value = var.create_capacity ? local.resource_group.name : null
}

output "capacity_name" {
  value = local.capacity_name
}

output "capacity_id" {
  description = "The capacity id in Fabric (not the Azure resource id)."
  value       = data.fabric_capacity.this.id
}

output "workspaces" {
  description = "Workspace name and id per environment. The Fabric CLI and fabric-cicd pipelines target these names."
  value = {
    for env, ws in fabric_workspace.this : env => {
      name = ws.display_name
      id   = ws.id
    }
  }
}
